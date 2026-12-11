import Foundation
import Observation
import Domain

/// My English tab: the learner's saved mistakes and expressions (from writing),
/// their saved spoken expressions, then the starter examples. Every card can be
/// heard in a British voice.
@MainActor
@Observable
public final class MyEnglishLibraryViewModel {
    public struct Section: Identifiable, Equatable, Sendable {
        public var id: String
        public var title: String
        public var cards: [MyEnglishViewModel.Card]
    }

    /// Saved writing entries, grouped by kind.
    public private(set) var sections: [Section] = []
    /// Saved spoken expressions, from practice turns.
    public private(set) var ownCards: [MyEnglishViewModel.Card] = []
    public private(set) var errorMessage: String?
    /// The card being read aloud.
    public private(set) var speakingCardID: UUID?
    public let examples: MyEnglishViewModel
    public let emptyText = "Nothing saved yet. Save corrections and expressions from your feedback and they'll appear here."

    private let entries: (any MyEnglishRepository)?
    private let expressionStore: (any ExpressionRepository)?
    private let synthesis: any SpeechSynthesisService
    private let evaluator: MasteryEvaluator
    private let locale = Locale(identifier: "en-GB")

    /// Full library: writing entries, spoken expressions and examples.
    public init(repository: any MyEnglishRepository, expressions: (any ExpressionRepository)? = nil,
                synthesis: any SpeechSynthesisService = SilentSpeechSynthesizer(),
                examples: [SavedExpression] = NaturalEnglishExamples.all, evaluator: MasteryEvaluator = MasteryEvaluator()) {
        self.entries = repository
        self.expressionStore = expressions
        self.synthesis = synthesis
        self.evaluator = evaluator
        self.examples = MyEnglishViewModel(expressions: examples, evaluator: evaluator)
    }

    /// Spoken expressions and examples only.
    public init(repository: any ExpressionRepository, synthesis: any SpeechSynthesisService,
                examples: [SavedExpression] = NaturalEnglishExamples.all, evaluator: MasteryEvaluator = MasteryEvaluator()) {
        self.entries = nil
        self.expressionStore = repository
        self.synthesis = synthesis
        self.evaluator = evaluator
        self.examples = MyEnglishViewModel(expressions: examples, evaluator: evaluator)
    }

    public var loadError: String? { errorMessage }
    public var isEmpty: Bool { sections.isEmpty && ownCards.isEmpty }
    public var hasOwnExpressions: Bool { !ownCards.isEmpty }
    public var title: String { "Natural British English" }
    public var subtitle: String {
        isEmpty
            ? "Examples to get you started. Save corrections after practice and they'll appear here."
            : "Your own English, from your practice."
    }
    public var ownSectionTitle: String { "Your expressions" }
    public var examplesSectionTitle: String { isEmpty ? "Examples" : "More examples" }

    public func load() async {
        errorMessage = nil
        if let entries {
            do {
                let saved = try await entries.entries()
                sections = MyEnglishEntryKind.allCases.compactMap { kind in
                    let cards = saved.filter { $0.kind == kind }.map(card)
                    return cards.isEmpty ? nil : Section(id: kind.rawValue, title: kind.title, cards: cards)
                }
            } catch {
                errorMessage = "Your saved English couldn't be loaded: \(error.localizedDescription)"
            }
        }
        if let expressionStore {
            do {
                ownCards = try await expressionStore.expressions().map(card)
            } catch {
                errorMessage = "Your expressions couldn't be loaded: \(error.localizedDescription)"
            }
        }
    }

    public func delete(id: UUID) async {
        do {
            if sections.contains(where: { $0.cards.contains { $0.id == id } }), let entries {
                try await entries.deleteEntry(id: id)
                sections = sections.compactMap { section in
                    var section = section
                    section.cards.removeAll { $0.id == id }
                    return section.cards.isEmpty ? nil : section
                }
            } else if let expressionStore {
                try await expressionStore.deleteExpression(id: id)
                ownCards.removeAll { $0.id == id }
            }
        } catch {
            errorMessage = "This couldn't be deleted: \(error.localizedDescription)"
        }
    }

    /// Reads the better wording aloud. Works for examples too.
    public func listen(to cardID: UUID) async {
        let all = sections.flatMap(\.cards) + ownCards + examples.cards
        guard let text = all.first(where: { $0.id == cardID })?.alternative else { return }
        speakingCardID = cardID
        await synthesis.speak(text, locale: locale, rate: .natural)
        if speakingCardID == cardID { speakingCardID = nil }
    }

    public func stopListening() async {
        speakingCardID = nil
        await synthesis.stop()
    }

    private func card(_ entry: MyEnglishEntry) -> MyEnglishViewModel.Card {
        let label = [entry.origin.title, entry.category?.title, entry.context.isEmpty ? nil : entry.context]
            .compactMap { $0 }.joined(separator: " · ")
        return MyEnglishViewModel.Card(
            id: entry.id, original: entry.expression.original, alternative: entry.expression.alternative,
            explanation: entry.expression.explanation, stageTitle: evaluator.stage(for: entry.expression.uses).title,
            sourceText: label)
    }

    private func card(_ expression: SavedExpression) -> MyEnglishViewModel.Card {
        MyEnglishViewModel.Card(id: expression.id, original: expression.original, alternative: expression.alternative,
                                explanation: expression.explanation, stageTitle: evaluator.stage(for: expression.uses).title)
    }
}
