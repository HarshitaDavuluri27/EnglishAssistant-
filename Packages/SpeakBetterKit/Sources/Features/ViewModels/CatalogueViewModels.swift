import Foundation
import Domain

/// Practice tab: scenarios grouped by category.
public struct PracticeViewModel: Sendable {
    public struct Section: Identifiable, Sendable {
        public var category: ScenarioCategory
        public var scenarios: [Scenario]
        public var id: String { category.id }
    }

    public let sections: [Section]

    public init(scenarios: [Scenario] = ScenarioCatalogue.all) {
        sections = ScenarioCategory.allCases.compactMap { category in
            let items = scenarios.filter { $0.category == category }
            return items.isEmpty ? nil : Section(category: category, scenarios: items)
        }
    }
}

/// Learn tab: what's coming and where the trusted free lessons are.
public struct LearnViewModel: Sendable {
    public struct Area: Identifiable, Equatable, Sendable {
        public var id: String
        public var title: String
        public var detail: String
        public var symbolName: String
        public var isAvailable: Bool
    }

    public let areas: [Area]
    public let lessonsTitle = "Trusted lessons"
    public let lessonsSubtitle = "Free lessons from the British Council open on their website."
    /// Linked, never copied: the British Council allows personal use with attribution.
    public let lessonsURL = URL(string: "https://learnenglish.britishcouncil.org/")!

    public init() {
        areas = [
            Area(id: "grammar", title: "Grammar", detail: "Short topics with instant answer checks.", symbolName: "textformat", isAvailable: false),
            Area(id: "listening", title: "Listening", detail: "British English audio with spoken or typed answers.", symbolName: "ear", isAvailable: false),
            Area(id: "vocabulary", title: "Vocabulary", detail: "Words and collocations from your own conversations.", symbolName: "character.book.closed", isAvailable: false),
            Area(id: "quizzes", title: "Quizzes", detail: "Original questions that link back to what you practised.", symbolName: "checklist", isAvailable: false),
        ]
    }
}

/// My English tab: natural British alternatives and how well each is known.
public struct MyEnglishViewModel: Sendable {
    public struct Card: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var original: String
        public var alternative: String
        public var explanation: String
        public var stageTitle: String
        /// Where a saved entry came from, for example "Writing · Grammar · Weekend news". Nil for examples.
        public var sourceText: String?

        public init(id: UUID, original: String, alternative: String, explanation: String, stageTitle: String, sourceText: String? = nil) {
            self.id = id
            self.original = original
            self.alternative = alternative
            self.explanation = explanation
            self.stageTitle = stageTitle
            self.sourceText = sourceText
        }
    }

    public let title = "Natural British English"
    public let subtitle = "Examples to get you started. Corrections you save from feedback appear above."
    public let cards: [Card]

    public init(expressions: [SavedExpression] = NaturalEnglishExamples.all, evaluator: MasteryEvaluator = MasteryEvaluator()) {
        cards = expressions.map {
            Card(id: $0.id, original: $0.original, alternative: $0.alternative,
                 explanation: $0.explanation, stageTitle: evaluator.stage(for: $0.uses).title)
        }
    }
}
