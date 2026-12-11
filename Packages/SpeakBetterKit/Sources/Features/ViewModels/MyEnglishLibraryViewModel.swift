import Foundation
import Observation
import Domain

/// My English: the learner's own saved mistakes and expressions, grouped, newest first.
@MainActor
@Observable
public final class MyEnglishLibraryViewModel {
    public struct Section: Identifiable, Equatable, Sendable {
        public var id: String
        public var title: String
        public var cards: [MyEnglishViewModel.Card]
    }

    public private(set) var sections: [Section] = []
    public private(set) var errorMessage: String?
    public var isEmpty: Bool { sections.isEmpty }
    public let emptyText = "Nothing saved yet. Save corrections and expressions from your writing feedback and they'll appear here."

    private let repository: any MyEnglishRepository
    private let evaluator: MasteryEvaluator

    public init(repository: any MyEnglishRepository, evaluator: MasteryEvaluator = MasteryEvaluator()) {
        self.repository = repository
        self.evaluator = evaluator
    }

    public func load() async {
        do {
            let entries = try await repository.entries()
            sections = MyEnglishEntryKind.allCases.compactMap { kind in
                let cards = entries.filter { $0.kind == kind }.map(card)
                return cards.isEmpty ? nil : Section(id: kind.rawValue, title: kind.title, cards: cards)
            }
            errorMessage = nil
        } catch {
            errorMessage = "Your saved English couldn't be loaded: \(error.localizedDescription)"
        }
    }

    public func delete(id: UUID) async {
        do {
            try await repository.deleteEntry(id: id)
            sections = sections.compactMap { section in
                var section = section
                section.cards.removeAll { $0.id == id }
                return section.cards.isEmpty ? nil : section
            }
        } catch {
            errorMessage = "This couldn't be deleted: \(error.localizedDescription)"
        }
    }

    private func card(_ entry: MyEnglishEntry) -> MyEnglishViewModel.Card {
        let label = [entry.origin.title, entry.category?.title, entry.context.isEmpty ? nil : entry.context]
            .compactMap { $0 }.joined(separator: " · ")
        return MyEnglishViewModel.Card(
            id: entry.id, original: entry.expression.original, alternative: entry.expression.alternative,
            explanation: entry.expression.explanation, stageTitle: evaluator.stage(for: entry.expression.uses).title,
            sourceText: label)
    }
}
