#if canImport(SwiftData)
import Foundation
import SwiftData
import Domain

/// My English entries in the same on-device store as everything else, as
/// `StoredItemRecord`s of their own kind. Never synced.
public actor SwiftDataMyEnglishRepository: MyEnglishRepository, ModelActor {
    nonisolated public let modelContainer: ModelContainer
    nonisolated public let modelExecutor: any ModelExecutor
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    static let kind = "myEnglish"

    public init(container: ModelContainer) {
        self.modelContainer = container
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: ModelContext(container))
    }

    @discardableResult
    public func saveEntry(_ entry: MyEnglishEntry) async throws -> MyEnglishEntry {
        let id = entry.id
        var byID = FetchDescriptor<StoredItemRecord>(predicate: #Predicate { $0.id == id })
        byID.fetchLimit = 1
        if let record = try modelContext.fetch(byID).first {
            record.payload = try encoder.encode(entry)
            record.date = entry.savedAt
            try modelContext.save()
            return entry
        }
        if let existing = try await entries().first(where: { $0.matchKey == entry.matchKey }) {
            return existing
        }
        modelContext.insert(StoredItemRecord(id: entry.id, kind: Self.kind, date: entry.savedAt, payload: try encoder.encode(entry)))
        try modelContext.save()
        return entry
    }

    public func entries() async throws -> [MyEnglishEntry] {
        let kind = Self.kind
        let descriptor = FetchDescriptor<StoredItemRecord>(
            predicate: #Predicate { $0.kind == kind },
            sortBy: [SortDescriptor(\.date, order: .reverse)])
        return try modelContext.fetch(descriptor).compactMap { try? decoder.decode(MyEnglishEntry.self, from: $0.payload) }
    }

    public func deleteEntry(id: UUID) async throws {
        var descriptor = FetchDescriptor<StoredItemRecord>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        guard let record = try modelContext.fetch(descriptor).first else { return }
        modelContext.delete(record)
        try modelContext.save()
    }
}
#endif
