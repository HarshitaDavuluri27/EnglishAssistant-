import Foundation

// After feedback, the learner rewrites the piece from their own text, with the
// corrections hidden, then sees what they fixed. Recall beats copying.

public struct RewriteTask: Equatable, Sendable {
    public var instruction: String
    /// Concrete things to do in the rewrite, most important first.
    public var checklist: [String]
}

public enum RewriteTaskBuilder {
    /// - Parameter limit: how many checklist items to give; a short list gets done.
    public static func make(feedback: WritingFeedback, task: WritingTask, limit: Int = 5) -> RewriteTask {
        var items: [String] = []
        let mistakes = feedback.corrections.filter { $0.kind != .naturalness && $0.kind != .register }
        let style = feedback.corrections.filter { $0.kind == .naturalness || $0.kind == .register }
        if !mistakes.isEmpty {
            items.append("Fix the \(mistakes.count == 1 ? "mistake" : "\(mistakes.count) mistakes") you were shown, without looking.")
        }
        if let first = style.first {
            items.append("Say \u{201C}\(first.original)\u{201D} in a more natural British way.")
        }
        if let upgrade = feedback.upgrades.first {
            items.append("Use \u{201C}\(upgrade.upgrade)\u{201D} instead of \u{201C}\(upgrade.original)\u{201D}.")
        }
        if let weakest = feedback.scores.filter({ $0.value < .effective }).min(by: { $0.value < $1.value })?.key {
            switch weakest {
            case .task: items.append("Cover every part of the task in \(task.lengthText).")
            case .organisation: items.append("Give each main idea its own paragraph and link them, for example with however or as a result.")
            case .grammar: items.append("Read each sentence back slowly and check the verb tenses.")
            case .vocabulary: items.append("Replace one word you repeat with a more precise one.")
            }
        }
        items.append("Try this language: \(task.focus).")
        return RewriteTask(
            instruction: "Rewrite your \(task.genre.title.lowercased()) from your own first version. The corrections stay hidden unless you ask for a hint.",
            checklist: Array(items.prefix(limit)))
    }
}

/// What changed between the first attempt and the rewrite, measured from the text.
public struct RewriteComparison: Equatable, Sendable {
    public enum Outcome: String, Equatable, Sendable {
        /// The original wording is gone and the suggestion is used.
        case fixed
        /// The original wording is gone, rewritten another way.
        case changed
        /// The original wording is still there.
        case unchanged
    }

    public struct Item: Equatable, Identifiable, Sendable {
        public var id: UUID
        public var original: String
        public var suggestion: String
        public var outcome: Outcome
    }

    public var items: [Item]
    public var wordCountBefore: Int
    public var wordCountAfter: Int

    public init(firstAttempt: String, firstFeedback: WritingFeedback, rewrite: String) {
        items = firstFeedback.corrections.map { correction in
            let hasOriginal = QuoteMatcher.text(rewrite, contains: correction.original)
            let hasSuggestion = QuoteMatcher.text(rewrite, contains: correction.suggestion)
            // When the suggestion only adds words ("the meeting" → "the meeting on Monday"),
            // the original is inside it, so look for the suggestion first. When it only
            // removes words ("discussed about" → "discussed"), look for the original first.
            let suggestionContainsOriginal = QuoteMatcher.text(correction.suggestion, contains: correction.original)
            let outcome: Outcome = switch (hasOriginal, hasSuggestion) {
            case (_, true) where suggestionContainsOriginal: .fixed
            case (true, _): .unchanged
            case (false, true): .fixed
            case (false, false): .changed
            }
            return Item(id: correction.id, original: correction.original, suggestion: correction.suggestion, outcome: outcome)
        }
        wordCountBefore = TextStatistics(text: firstAttempt).wordCount
        wordCountAfter = TextStatistics(text: rewrite).wordCount
    }

    /// Corrections dealt with, either with the suggestion or another way.
    public var resolvedCount: Int { items.count(where: { $0.outcome != .unchanged }) }
}
