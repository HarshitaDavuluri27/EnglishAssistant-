import Foundation

// Grammar and vocabulary feedback, shared by lesson follow-up answers and writing.
// Corrections never replace the learner's words: the original is kept and shown
// next to the suggestion.

public enum CorrectionKind: String, Codable, CaseIterable, Sendable {
    case grammar, vocabulary, wordOrder, spelling, punctuation, register, naturalness

    public var title: String {
        switch self {
        case .grammar: "Grammar"
        case .vocabulary: "Word choice"
        case .wordOrder: "Word order"
        case .spelling: "Spelling"
        case .punctuation: "Punctuation"
        case .register: "Tone"
        case .naturalness: "More natural"
        }
    }

    /// Accepts the model's wording, which may vary slightly.
    public init?(loose value: String) {
        let key = value.lowercased().replacing(" ", with: "")
        switch key {
        case "grammar": self = .grammar
        case "vocabulary", "wordchoice", "collocation": self = .vocabulary
        case "wordorder": self = .wordOrder
        case "spelling": self = .spelling
        case "punctuation": self = .punctuation
        case "register", "tone", "formality": self = .register
        case "naturalness", "natural", "style", "fluency": self = .naturalness
        default: return nil
        }
    }
}

public struct Correction: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    /// The learner's words, exactly as written or transcribed.
    public var original: String
    public var suggestion: String
    public var explanation: String
    public var kind: CorrectionKind

    public init(id: UUID = UUID(), original: String, suggestion: String, explanation: String, kind: CorrectionKind) {
        self.id = id
        self.original = original
        self.suggestion = suggestion
        self.explanation = explanation
        self.kind = kind
    }
}

/// A plainer word the learner used and a richer one to aim for.
public struct VocabularyUpgrade: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var original: String
    public var upgrade: String
    public var example: String

    public init(id: UUID = UUID(), original: String, upgrade: String, example: String) {
        self.id = id
        self.original = original
        self.upgrade = upgrade
        self.example = example
    }
}

/// Model output for corrections, before checking.
public struct CorrectionDraft: Equatable, Sendable {
    public var original: String
    public var suggestion: String
    public var explanation: String
    public var kind: String

    public init(original: String, suggestion: String, explanation: String, kind: String) {
        self.original = original
        self.suggestion = suggestion
        self.explanation = explanation
        self.kind = kind
    }
}

public struct UpgradeDraft: Equatable, Sendable {
    public var original: String
    public var upgrade: String
    public var example: String

    public init(original: String, upgrade: String, example: String) {
        self.original = original
        self.upgrade = upgrade
        self.example = example
    }
}

public enum FeedbackValidation {
    /// Keeps corrections that quote the learner's text and actually change something.
    public static func corrections(_ drafts: [CorrectionDraft], in text: String, limit: Int = 8) -> [Correction] {
        var seen = Set<String>()
        return drafts.compactMap { draft -> Correction? in
            let original = draft.original.trimmingCharacters(in: .whitespacesAndNewlines)
            let suggestion = draft.suggestion.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !original.isEmpty, !suggestion.isEmpty,
                  QuoteMatcher.normalised(original) != QuoteMatcher.normalised(suggestion),
                  QuoteMatcher.text(text, contains: original),
                  seen.insert(QuoteMatcher.normalised(original)).inserted
            else { return nil }
            return Correction(original: original, suggestion: suggestion,
                              explanation: draft.explanation.trimmingCharacters(in: .whitespacesAndNewlines),
                              kind: CorrectionKind(loose: draft.kind) ?? .grammar)
        }
        .prefix(limit).map { $0 }
    }

    public static func upgrades(_ drafts: [UpgradeDraft], in text: String, limit: Int = 5) -> [VocabularyUpgrade] {
        drafts.compactMap { draft -> VocabularyUpgrade? in
            let original = draft.original.trimmingCharacters(in: .whitespacesAndNewlines)
            let upgrade = draft.upgrade.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !original.isEmpty, !upgrade.isEmpty,
                  QuoteMatcher.normalised(original) != QuoteMatcher.normalised(upgrade),
                  QuoteMatcher.text(text, contains: original)
            else { return nil }
            return VocabularyUpgrade(original: original, upgrade: upgrade, example: draft.example.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        .prefix(limit).map { $0 }
    }
}

// MARK: - Answers to lesson follow-up questions

public struct AnswerFeedback: Codable, Equatable, Sendable {
    /// Whether the answer addresses the question. Nil when it couldn't be judged.
    public var answersTheQuestion: Bool?
    /// Whether the lesson's grammar or language was used.
    public var usedFocus: Bool?
    public var corrections: [Correction]
    public var upgrades: [VocabularyUpgrade]
    /// The learner's answer rewritten correctly, keeping their meaning.
    public var improvedAnswer: String?
    public var comment: String
    public var rubric: RubricLevel
    public var source: FeedbackSource

    public init(answersTheQuestion: Bool?, usedFocus: Bool?, corrections: [Correction], upgrades: [VocabularyUpgrade],
                improvedAnswer: String?, comment: String, rubric: RubricLevel, source: FeedbackSource) {
        self.answersTheQuestion = answersTheQuestion
        self.usedFocus = usedFocus
        self.corrections = corrections
        self.upgrades = upgrades
        self.improvedAnswer = improvedAnswer
        self.comment = comment
        self.rubric = rubric
        self.source = source
    }
}

/// What an answer is responding to: a lesson question or an advanced challenge.
public struct AnswerContext: Equatable, Sendable {
    public var prompt: String
    /// The language the answer should show, for example "the third conditional".
    public var focus: String
    public var focusKeywords: [String]
    public var mode: AnswerMode
    public var level: CEFRLevel

    public init(prompt: String, focus: String, focusKeywords: [String], mode: AnswerMode, level: CEFRLevel) {
        self.prompt = prompt
        self.focus = focus
        self.focusKeywords = focusKeywords
        self.mode = mode
        self.level = level
    }
}

public protocol AnswerChecker: Sendable {
    func check(answer: String, context: AnswerContext) async throws -> AnswerFeedback
}

/// Built-in answer check: length and whether the lesson's key language appears.
/// It can't judge grammar and says so.
public struct RuleBasedAnswerChecker: AnswerChecker {
    public init() {}

    public func check(answer: String, context question: AnswerContext) async throws -> AnswerFeedback {
        let words = SpeechMetricsCalculator.words(in: answer).count
        let usedFocus: Bool? = question.focusKeywords.isEmpty ? nil
            : question.focusKeywords.contains { QuoteMatcher.text(answer, contains: $0) }
        let minimum = question.mode == .written ? 25 : 15
        let rubric: RubricLevel = switch (words >= minimum, usedFocus ?? true) {
        case (true, true): .developing // Capped: grammar wasn't checked.
        case (true, false), (false, true): .developing
        case (false, false): .needsPractice
        }
        var comment = words >= minimum ? "Good length." : "Try to say a little more: aim for at least \(minimum) words."
        if usedFocus == false, let example = question.focusKeywords.first {
            comment += " Try using the lesson's language, for example \u{201C}\(example)\u{201D}."
        } else if usedFocus == true {
            comment += " You used the lesson's language."
        }
        comment += " A detailed grammar check needs Apple Intelligence."
        return AnswerFeedback(answersTheQuestion: nil, usedFocus: usedFocus, corrections: [], upgrades: [], improvedAnswer: nil,
                              comment: comment, rubric: rubric, source: .builtInRules)
    }
}

/// Model output for an answer check, before checking.
public struct AnswerDraft: Equatable, Sendable {
    public var answersTheQuestion: Bool
    public var usedFocus: Bool
    public var corrections: [CorrectionDraft]
    public var upgrades: [UpgradeDraft]
    public var improvedAnswer: String
    public var comment: String
    public var rubric: Int

    public init(answersTheQuestion: Bool, usedFocus: Bool, corrections: [CorrectionDraft], upgrades: [UpgradeDraft],
                improvedAnswer: String, comment: String, rubric: Int) {
        self.answersTheQuestion = answersTheQuestion
        self.usedFocus = usedFocus
        self.corrections = corrections
        self.upgrades = upgrades
        self.improvedAnswer = improvedAnswer
        self.comment = comment
        self.rubric = rubric
    }

    public func validated(answer: String) -> AnswerFeedback {
        let corrections = FeedbackValidation.corrections(self.corrections, in: answer)
        var grade = RubricLevel(rawValue: min(max(rubric, 1), 4)) ?? .developing
        // An answer that misses the question can't be Effective, however polished.
        if !answersTheQuestion { grade = min(grade, .developing) }
        // Several grammar slips keep it below Strong.
        if corrections.count(where: { $0.kind == .grammar }) >= 3 { grade = min(grade, .effective) }
        let improved = improvedAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        return AnswerFeedback(
            answersTheQuestion: answersTheQuestion, usedFocus: usedFocus,
            corrections: corrections,
            upgrades: FeedbackValidation.upgrades(upgrades, in: answer),
            improvedAnswer: improved.isEmpty || QuoteMatcher.normalised(improved) == QuoteMatcher.normalised(answer) ? nil : improved,
            comment: comment.trimmingCharacters(in: .whitespacesAndNewlines),
            rubric: grade, source: .onDeviceModel)
    }
}
