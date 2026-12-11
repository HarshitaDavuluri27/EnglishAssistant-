import Foundation
import Testing
@testable import Domain
@testable import Infrastructure

@Suite("Plan: recordings are stored as files and can be deleted")
struct AudioFileStoreTests {
    func makeStore() throws -> AudioFileStore {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("SpeakBetterTests-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return AudioFileStore(directory: dir)
    }

    @Test func newFilesAreUniqueM4A() throws {
        let store = try makeStore()
        let a = store.newFileName(), b = store.newFileName()
        #expect(a != b)
        #expect(a.hasSuffix(".m4a"))
    }

    @Test func filesLiveInTheRecordingsFolder() throws {
        let store = try makeStore()
        #expect(store.url(for: "x.m4a").deletingLastPathComponent().standardizedFileURL == store.directory.standardizedFileURL)
    }

    @Test func deleteRemovesTheFile() throws {
        let store = try makeStore()
        let url = store.url(for: "x.m4a")
        try Data([1, 2, 3]).write(to: url)
        store.delete(fileName: "x.m4a")
        #expect(!FileManager.default.fileExists(atPath: url.path))
        store.delete(fileName: "missing.m4a") // no crash
    }
}

#if canImport(SwiftData)
@Suite("Plan: local SwiftData storage")
struct SwiftDataRepositoryTests {
    func makeRepository(store: AudioFileStore? = nil) throws -> SwiftDataLearningRepository {
        SwiftDataLearningRepository(container: try PersistenceController.makeContainer(inMemory: true), audioFiles: store)
    }

    func session(_ offset: TimeInterval, file: String = "\(UUID()).m4a") -> PracticeSession {
        PracticeSession(scenarioID: "smalltalk.weekend", startedAt: Date(timeIntervalSince1970: 1_700_000_000 + offset),
                        audio: RecordedAudio(fileName: file, duration: 10),
                        transcript: Transcript(text: "Hello", localeIdentifier: "en-GB", engine: .fake),
                        transcriptionIssue: nil, metrics: SpeechMetrics(duration: 10, wordCount: 1))
    }

    @Test func profileDefaultsThenPersists() async throws {
        let repo = try makeRepository()
        #expect(try await repo.loadProfile() == .default)
        var profile = LearningProfile.default
        profile.dailyMinutes = 25
        try await repo.saveProfile(profile)
        profile.dailyMinutes = 30
        try await repo.saveProfile(profile)
        #expect(try await repo.loadProfile().dailyMinutes == 30)
    }

    @Test func sessionsComeBackNewestFirstAndLimited() async throws {
        let repo = try makeRepository()
        let a = session(0), b = session(100), c = session(200)
        for s in [b, a, c] { try await repo.save(s) }
        #expect(try await repo.recentSessions(limit: 10).map(\.id) == [c.id, b.id, a.id])
        #expect(try await repo.recentSessions(limit: 2).count == 2)
        #expect(try await repo.recentSessions(limit: 10).first == c, "Stored value round-trips exactly")
    }

    @Test func savingTwiceUpdatesInsteadOfDuplicating() async throws {
        let repo = try makeRepository()
        var s = session(0)
        try await repo.save(s)
        s.transcript?.text = "Hello again"
        try await repo.save(s)
        let all = try await repo.recentSessions(limit: 10)
        #expect(all.count == 1)
        #expect(all.first?.transcript?.text == "Hello again")
    }

    @Test func deletingASessionDeletesItsAudio() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("SpeakBetterTests-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let store = AudioFileStore(directory: dir)
        let repo = try makeRepository(store: store)
        let s = session(0, file: "take.m4a")
        try Data([0]).write(to: store.url(for: "take.m4a"))
        try await repo.save(s)
        try await repo.deleteSession(id: s.id)
        #expect(try await repo.recentSessions(limit: 10).isEmpty)
        #expect(!FileManager.default.fileExists(atPath: store.url(for: "take.m4a").path))
        try await repo.deleteSession(id: UUID()) // unknown id is harmless
    }

    @Test func myEnglishExpressionsPersistAndDelete() async throws {
        let repository = try makeRepository()
        var expression = SavedExpression(original: "on the weekend", alternative: "at the weekend", explanation: "British usage.")
        try await repository.saveExpression(expression)
        expression.uses.append(ExpressionUse(sessionID: UUID(), date: Date(), mode: .guidedRepetition, wasCorrect: true))
        try await repository.saveExpression(expression)

        let saved = try await repository.expressions()
        #expect(saved.count == 1)
        #expect(saved.first?.uses.count == 1)
        // Expressions don't show up as results.
        #expect(try await repository.results(limit: 10).isEmpty)

        try await repository.deleteExpression(id: expression.id)
        #expect(try await repository.expressions().isEmpty)
    }
}
#endif
