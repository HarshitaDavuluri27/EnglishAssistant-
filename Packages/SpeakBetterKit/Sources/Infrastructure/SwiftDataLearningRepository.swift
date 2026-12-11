#if canImport(SwiftData)
import Foundation
import SwiftData
import Domain

// SwiftData stores a few indexed columns plus the full domain value as JSON.
// That keeps the schema small while the domain model is still changing.

@Model
final class PracticeSessionRecord {
    @Attribute(.unique) var id: UUID
    var startedAt: Date
    var scenarioID: String
    var audioFileName: String
    var payload: Data

    init(id: UUID, startedAt: Date, scenarioID: String, audioFileName: String, payload: Data) {
        self.id = id
        self.startedAt = startedAt
        self.scenarioID = scenarioID
        self.audioFileName = audioFileName
        self.payload = payload
    }
}

@Model
final class LearningProfileRecord {
    var updatedAt: Date
    var payload: Data

    init(updatedAt: Date, payload: Data) {
        self.updatedAt = updatedAt
        self.payload = payload
    }
}

/// Results, lesson completions and writing, stored the same way: a kind, a date and JSON.
@Model
final class StoredItemRecord {
    @Attribute(.unique) var id: UUID
    var kind: String
    var date: Date
    var payload: Data

    init(id: UUID, kind: String, date: Date, payload: Data) {
        self.id = id
        self.kind = kind
        self.date = date
        self.payload = payload
    }
}

public enum PersistenceController {
    static let schema = Schema([PracticeSessionRecord.self, LearningProfileRecord.self, StoredItemRecord.self])

    /// The on-device store. Never synced: no CloudKit, no backend.
    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            AppConstants.storeName,
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            allowsSave: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}

/// LearningRepository backed by SwiftData. Deleting a session also deletes its audio file.
public actor SwiftDataLearningRepository: ProfileRepository, PracticeSessionRepository, PracticeResultRepository,
    LessonProgressRepository, WritingRepository, ModelActor {
    nonisolated public let modelContainer: ModelContainer
    nonisolated public let modelExecutor: any ModelExecutor
    private let audioFiles: AudioFileStore?
    let now: @Sendable () -> Date
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(container: ModelContainer, audioFiles: AudioFileStore?, now: @escaping @Sendable () -> Date) {
        self.modelContainer = container
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: ModelContext(container))
        self.audioFiles = audioFiles
        self.now = now
    }

    public func loadProfile() async throws -> LearningProfile {
        var descriptor = FetchDescriptor<LearningProfileRecord>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        guard let record = try modelContext.fetch(descriptor).first else { return .default }
        return (try? decoder.decode(LearningProfile.self, from: record.payload)) ?? .default
    }

    public func saveProfile(_ profile: LearningProfile) async throws {
        let payload = try encoder.encode(profile)
        let existing = try modelContext.fetch(FetchDescriptor<LearningProfileRecord>())
        if let record = existing.first {
            record.payload = payload
            record.updatedAt = now()
            existing.dropFirst().forEach { modelContext.delete($0) }
        } else {
            modelContext.insert(LearningProfileRecord(updatedAt: now(), payload: payload))
        }
        try modelContext.save()
    }

    public func save(_ session: PracticeSession) async throws {
        let payload = try encoder.encode(session)
        if let record = try record(id: session.id) {
            record.payload = payload
            record.startedAt = session.startedAt
            record.scenarioID = session.scenarioID
            record.audioFileName = session.audio.fileName
        } else {
            modelContext.insert(PracticeSessionRecord(
                id: session.id,
                startedAt: session.startedAt,
                scenarioID: session.scenarioID,
                audioFileName: session.audio.fileName,
                payload: payload
            ))
        }
        try modelContext.save()
    }

    public func recentSessions(limit: Int) async throws -> [PracticeSession] {
        var descriptor = FetchDescriptor<PracticeSessionRecord>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        descriptor.fetchLimit = limit
        return try modelContext.fetch(descriptor).compactMap { try? decoder.decode(PracticeSession.self, from: $0.payload) }
    }

    public func deleteSession(id: UUID) async throws {
        guard let record = try record(id: id) else { return }
        let fileName = record.audioFileName
        modelContext.delete(record)
        try modelContext.save()
        audioFiles?.delete(fileName: fileName)
    }

    // MARK: Results, lessons and writing

    enum Kind {
        static let result = "result"
        static let lesson = "lesson"
        static let writing = "writing"
    }

    public func saveResult(_ result: PracticeResult) async throws {
        try upsert(result, id: result.id, kind: Kind.result, date: result.date)
    }

    public func results(limit: Int) async throws -> [PracticeResult] {
        try items(kind: Kind.result, limit: limit)
    }

    public func completions() async throws -> [LessonCompletion] {
        try items(kind: Kind.lesson, limit: 1_000)
    }

    public func saveCompletion(_ completion: LessonCompletion) async throws {
        try upsert(completion, id: completion.id, kind: Kind.lesson, date: completion.date)
    }

    public func saveSubmission(_ submission: WritingSubmission) async throws {
        try upsert(submission, id: submission.id, kind: Kind.writing, date: submission.date)
    }

    public func submissions(limit: Int) async throws -> [WritingSubmission] {
        try items(kind: Kind.writing, limit: limit)
    }

    func upsert<Value: Encodable>(_ value: Value, id: UUID, kind: String, date: Date) throws {
        let payload = try encoder.encode(value)
        var descriptor = FetchDescriptor<StoredItemRecord>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        if let record = try modelContext.fetch(descriptor).first {
            record.payload = payload
            record.date = date
        } else {
            modelContext.insert(StoredItemRecord(id: id, kind: kind, date: date, payload: payload))
        }
        try modelContext.save()
    }

    func items<Value: Decodable>(kind: String, limit: Int) throws -> [Value] {
        var descriptor = FetchDescriptor<StoredItemRecord>(
            predicate: #Predicate { $0.kind == kind },
            sortBy: [SortDescriptor(\.date, order: .reverse)])
        descriptor.fetchLimit = limit
        return try modelContext.fetch(descriptor).compactMap { try? decoder.decode(Value.self, from: $0.payload) }
    }

    private func record(id: UUID) throws -> PracticeSessionRecord? {
        var descriptor = FetchDescriptor<PracticeSessionRecord>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }
}
#endif
