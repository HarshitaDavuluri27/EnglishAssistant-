import Foundation

// My English: the learner's own mistakes and the expressions they want to use,
// saved from feedback. The original wording is always kept beside the better one.

public enum MyEnglishEntryKind: String, Codable, CaseIterable, Sendable {
    /// Something the learner got wrong, with the correction.
    case mistake
    /// A richer or more natural way to say something the learner said correctly.
    case expression

    public var title: String {
        switch self {
        case .mistake: "Mistakes to fix"
        case .expression: "Expressions to use"
        }
    }
}

/// Where an entry came from, so the learner can see the context later.
public enum MyEnglishOrigin: String, Codable, Sendable {
    case writing, speaking, lesson

    public var title: String {
        switch self {
        case .writing: "Writing"
        case .speaking: "Speaking"
        case .lesson: "Lesson"
        }
    }
}

public struct MyEnglishEntry: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var savedAt: Date
    public var kind: MyEnglishEntryKind
    /// Original wording, the better wording, the explanation and mastery uses.
    public var expression: SavedExpression
    /// The kind of correction, for a mistake. Nil for an expression.
    public var category: CorrectionKind?
    public var origin: MyEnglishOrigin
    /// A short label such as the writing task's title.
    public var context: String

    public init(id: UUID = UUID(), savedAt: Date, kind: MyEnglishEntryKind, expression: SavedExpression,
                category: CorrectionKind?, origin: MyEnglishOrigin, context: String) {
        self.id = id
        self.savedAt = savedAt
        self.kind = kind
        self.expression = expression
        self.category = category
        self.origin = origin
        self.context = context
    }

    /// A correction becomes a mistake to fix. Corrections that only make wording more
    /// natural or change the tone are expressions: the original wasn't wrong.
    public init(correction: Correction, origin: MyEnglishOrigin, context: String, savedAt: Date) {
        let isStyle = correction.kind == .naturalness || correction.kind == .register
        self.init(savedAt: savedAt, kind: isStyle ? .expression : .mistake,
                  expression: SavedExpression(original: correction.original, alternative: correction.suggestion,
                                              explanation: correction.explanation),
                  category: correction.kind, origin: origin, context: context)
    }

    public init(upgrade: VocabularyUpgrade, origin: MyEnglishOrigin, context: String, savedAt: Date) {
        self.init(savedAt: savedAt, kind: .expression,
                  expression: SavedExpression(original: upgrade.original, alternative: upgrade.upgrade, explanation: upgrade.example),
                  category: nil, origin: origin, context: context)
    }

    /// Two entries with the same wording are the same thing to learn, wherever they came from.
    public var matchKey: String {
        QuoteMatcher.normalised(expression.original) + "→" + QuoteMatcher.normalised(expression.alternative)
    }
}

public protocol MyEnglishRepository: Sendable {
    /// Saves the entry, or does nothing when one with the same wording is already saved.
    /// Returns the entry that is stored.
    @discardableResult
    func saveEntry(_ entry: MyEnglishEntry) async throws -> MyEnglishEntry
    /// Most recent first.
    func entries() async throws -> [MyEnglishEntry]
    func deleteEntry(id: UUID) async throws
}
