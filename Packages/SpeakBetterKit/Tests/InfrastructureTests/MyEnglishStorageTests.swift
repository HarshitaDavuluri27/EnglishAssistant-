import Foundation
import Testing
@testable import Domain
@testable import Infrastructure

#if canImport(SwiftData)
@Suite("Writing: My English entries are stored on the device")
struct SwiftDataMyEnglishRepositoryTests {
    func entry(_ original: String, _ alternative: String, savedAt: TimeInterval) -> MyEnglishEntry {
        MyEnglishEntry(savedAt: Date(timeIntervalSince1970: savedAt), kind: .mistake,
                       expression: SavedExpression(original: original, alternative: alternative, explanation: ""),
                       category: .grammar, origin: .writing, context: "Weekend news")
    }

    @Test func savesNewestFirstSkipsDuplicatesAndDeletes() async throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let repository = SwiftDataMyEnglishRepository(container: container)
        let first = entry("I goed", "I went", savedAt: 100)
        try await repository.saveEntry(first)
        try await repository.saveEntry(entry("discussed about", "discussed", savedAt: 200))
        let duplicate = try await repository.saveEntry(entry("I GOED.", "I went", savedAt: 300))
        #expect(duplicate.id == first.id)

        let saved = try await repository.entries()
        #expect(saved.map(\.expression.original) == ["discussed about", "I goed"])

        try await repository.deleteEntry(id: first.id)
        #expect(try await repository.entries().map(\.expression.original) == ["discussed about"])
    }

    @Test func doesNotMixWithOtherStoredItems() async throws {
        let container = try PersistenceController.makeContainer(inMemory: true)
        let learning = SwiftDataLearningRepository(container: container, audioFiles: nil, now: { Date(timeIntervalSince1970: 1_800_000_000) })
        let task = WritingTaskCatalogue.all[0]
        try await learning.saveSubmission(WritingSubmission(date: Date(), task: task, text: "Hello", feedback: nil))
        let repository = SwiftDataMyEnglishRepository(container: container)
        #expect(try await repository.entries().isEmpty)
        #expect(try await learning.submissions(limit: 5).count == 1)
    }
}
#endif
