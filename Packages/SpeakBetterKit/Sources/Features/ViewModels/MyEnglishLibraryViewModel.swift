import Foundation
import Observation
import Domain

/// My English tab: the learner's own saved expressions first, then the starter
/// examples. Each one can be heard in a British voice.
@MainActor
@Observable
public final class MyEnglishLibraryViewModel {
    public private(set) var ownCards: [MyEnglishViewModel.Card] = []
    public private(set) var loadError: String?
    /// The card being read aloud.
    public private(set) var speakingCardID: UUID?
    public let examples: MyEnglishViewModel

    private let repository: any ExpressionRepository
    private let synthesis: any SpeechSynthesisService
    private let evaluator: MasteryEvaluator
    private var expressions: [SavedExpression] = []
    private var locale = Locale(identifier: "en-GB")

    public init(repository: any ExpressionRepository, synthesis: any SpeechSynthesisService,
                examples: [SavedExpression] = NaturalEnglishExamples.all, evaluator: MasteryEvaluator = MasteryEvaluator()) {
        self.repository = repository
        self.synthesis = synthesis
        self.evaluator = evaluator
        self.examples = MyEnglishViewModel(expressions: examples, evaluator: evaluator)
    }

    public var title: String { "Natural British English" }

    public var subtitle: String {
        ownCards.isEmpty
            ? "Examples to get you started. Save corrections after a practice turn and they'll appear here."
            : "Your own expressions, from your practice."
    }

    public var ownSectionTitle: String { "Your expressions" }
    public var examplesSectionTitle: String { ownCards.isEmpty ? "Examples" : "More examples" }
    public var hasOwnExpressions: Bool { !ownCards.isEmpty }

    public func load() async {
        do {
            expressions = try await repository.expressions()
            loadError = nil
        } catch {
            loadError = "Your expressions couldn't be loaded: \(error.localizedDescription)"
        }
        ownCards = expressions.map { card($0) }
    }

    public func delete(id: UUID) async {
        do {
            try await repository.deleteExpression(id: id)
            expressions.removeAll { $0.id == id }
            ownCards = expressions.map { card($0) }
        } catch {
            loadError = "That expression couldn't be deleted: \(error.localizedDescription)"
        }
    }

    /// Reads the better wording aloud. Works for examples too.
    public func listen(to cardID: UUID) async {
        guard let text = (ownCards + examples.cards).first(where: { $0.id == cardID })?.alternative else { return }
        speakingCardID = cardID
        await synthesis.speak(text, locale: locale, rate: .natural)
        if speakingCardID == cardID { speakingCardID = nil }
    }

    public func stopListening() async {
        speakingCardID = nil
        await synthesis.stop()
    }

    private func card(_ expression: SavedExpression) -> MyEnglishViewModel.Card {
        MyEnglishViewModel.Card(id: expression.id, original: expression.original, alternative: expression.alternative,
                                explanation: expression.explanation, stageTitle: evaluator.stage(for: expression.uses).title)
    }
}
