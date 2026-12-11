import Foundation
import Testing
@testable import Domain
@testable import Infrastructure

/// Records what was asked of the file system, without touching the disk.
final class InMemoryFileStorage: FileStorage, @unchecked Sendable {
    // Guarded by `lock`: tests call in from several tasks.
    private let lock = NSLock()
    private var _protectedDirectories: [URL] = []
    private var _removed: [URL] = []
    let supportDirectory: URL?

    init(supportDirectory: URL? = URL(filePath: "/support", directoryHint: .isDirectory)) {
        self.supportDirectory = supportDirectory
    }

    struct Unavailable: Error {}

    var protectedDirectories: [URL] { lock.withLock { _protectedDirectories } }
    var removed: [URL] { lock.withLock { _removed } }

    func applicationSupportDirectory() throws -> URL {
        guard let supportDirectory else { throw Unavailable() }
        return supportDirectory
    }

    var temporaryDirectory: URL { URL(filePath: "/tmp", directoryHint: .isDirectory) }

    func createProtectedDirectory(at url: URL) throws {
        lock.withLock { _protectedDirectories.append(url) }
    }

    func removeItem(at url: URL) throws {
        lock.withLock { _removed.append(url) }
    }
}

@Suite("Plan: recordings are stored as files and can be deleted")
struct AudioFileStoreTests {
    @Test func newFilesAreUniqueM4A() {
        let store = AudioFileStore(directory: URL(filePath: "/r", directoryHint: .isDirectory), files: InMemoryFileStorage())
        let a = store.newFileName(), b = store.newFileName()
        #expect(a != b)
        #expect(a.hasSuffix(".m4a"))
    }

    @Test func recordingsLiveInAProtectedFolderInApplicationSupport() throws {
        let files = InMemoryFileStorage()
        let store = try AudioFileStore.makeDefault(files: files)
        #expect(store.directory.path() == "/support/Recordings/")
        #expect(files.protectedDirectories == [store.directory])
        #expect(store.url(for: "x.m4a").deletingLastPathComponent() == store.directory)
    }

    @Test func fallsBackToTheTemporaryFolder() {
        let store = AudioFileStore.makeWithFallback(files: InMemoryFileStorage(supportDirectory: nil))
        #expect(store.directory.path() == "/tmp/")
    }

    @Test func deleteRemovesTheFile() {
        let files = InMemoryFileStorage()
        let store = AudioFileStore(directory: URL(filePath: "/r", directoryHint: .isDirectory), files: files)
        store.delete(fileName: "x.m4a")
        #expect(files.removed == [store.url(for: "x.m4a")])
    }
}

@Suite("FileManager adapter")
struct FileManagerStorageTests {
    @Test func createsFoldersAndRemovesFiles() throws {
        let storage = FileManagerStorage()
        let dir = storage.temporaryDirectory.appending(path: "SpeakBetterTests-\(UUID())", directoryHint: .isDirectory)
        try storage.createProtectedDirectory(at: dir)
        let file = dir.appending(path: "x.m4a")
        try Data([1, 2, 3]).write(to: file)
        try storage.removeItem(at: file)
        #expect((try? Data(contentsOf: file)) == nil)
        try storage.removeItem(at: dir)
    }
}

#if canImport(SwiftData)
@Suite("Plan: local SwiftData storage")
struct SwiftDataRepositoryTests {
    func makeRepository(store: AudioFileStore? = nil) throws -> SwiftDataLearningRepository {
        SwiftDataLearningRepository(container: try PersistenceController.makeContainer(inMemory: true), audioFiles: store,
                                    now: { Date(timeIntervalSince1970: 1_800_000_000) })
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
        let files = InMemoryFileStorage()
        let store = AudioFileStore(directory: URL(filePath: "/r", directoryHint: .isDirectory), files: files)
        let repo = try makeRepository(store: store)
        let s = session(0, file: "take.m4a")
        try await repo.save(s)
        try await repo.deleteSession(id: s.id)
        #expect(try await repo.recentSessions(limit: 10).isEmpty)
        #expect(files.removed == [store.url(for: "take.m4a")])
        try await repo.deleteSession(id: UUID()) // unknown id is harmless
        #expect(files.removed.count == 1)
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
