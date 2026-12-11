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
