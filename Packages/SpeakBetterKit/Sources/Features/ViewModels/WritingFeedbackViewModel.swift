import Foundation
import Domain

/// One piece of feedback ready to show: the learner's text with the corrected
/// spans marked, each correction beside the original, scores and a rewrite task.
public struct WritingFeedbackViewModel: Equatable, Sendable {
    /// A run of the learner's text. Marked runs are words a correction refers to.
    public struct Segment: Identifiable, Equatable, Sendable {
        public var id: Int
        public var text: String
        /// The correction this run belongs to, or nil for unmarked text.
        public var correctionID: UUID?
        /// 1-based number shown next to the run and its correction.
        public var number: Int?
    }

    public struct CriterionRow: Identifiable, Equatable, Sendable {
        public var id: String
        public var title: String
        public var levelTitle: String
        /// Nil when the criterion couldn't be judged.
        public var level: RubricLevel?
        public var isPositive: Bool { (level ?? .needsPractice) >= .effective }
    }

    public struct CorrectionRow: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var number: Int
        public var kindTitle: String
        public var original: String
        public var suggestion: String
        public var explanation: String
        /// True for a mistake, false when the original was fine and this is just more natural.
        public var isMistake: Bool
    }

    public struct UpgradeRow: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var original: String
        public var upgrade: String
        public var example: String
    }

    public let overallTitle: String
    public let overall: RubricLevel
    public let sourceNote: String
    public let wordCountText: String
    public let criteria: [CriterionRow]
    public let segments: [Segment]
    public let corrections: [CorrectionRow]
    public let upgrades: [UpgradeRow]
    public let strengths: [String]
    public let nextSteps: [String]
    public let modelParagraph: String?
    public let rewrite: RewriteTask
    public let noCorrectionsText: String?

    public init(text: String, feedback: WritingFeedback, task: WritingTask) {
        overall = feedback.overall
        overallTitle = Strings.WritingPractice.overall(feedback.overall.title)
        sourceNote = WritingCopy.sourceNote(feedback.source)
        wordCountText = Strings.WritingPractice.wordsTask(feedback.wordCount, task.lengthText)
        criteria = WritingCriterion.allCases.map { criterion in
            let level = feedback.scores[criterion]
            return CriterionRow(id: criterion.rawValue, title: criterion.title, levelTitle: level?.title ?? Strings.WritingPractice.notChecked, level: level)
        }
        let numbered = feedback.corrections.enumerated().map { ($0.offset + 1, $0.element) }
        corrections = numbered.map { number, correction in
            CorrectionRow(id: correction.id, number: number, kindTitle: correction.kind.title, original: correction.original,
                          suggestion: correction.suggestion, explanation: correction.explanation,
                          isMistake: correction.kind != .naturalness && correction.kind != .register)
        }
        upgrades = feedback.upgrades.map { UpgradeRow(id: $0.id, original: $0.original, upgrade: $0.upgrade, example: $0.example) }
        segments = Self.segments(text: text, corrections: feedback.corrections)
        strengths = feedback.strengths
        nextSteps = feedback.nextSteps
        modelParagraph = feedback.modelParagraph
        rewrite = RewriteTaskBuilder.make(feedback: feedback, task: task)
        noCorrectionsText = switch (feedback.source, feedback.corrections.isEmpty) {
        case (.onDeviceModel, true): Strings.WritingPractice.noCorrectionsThisTimeWell
        case (.builtInRules, _): Strings.WritingPractice.correctionsNeedAppleIntelligenceSo
        default: nil
        }
    }

    /// Splits the text into runs, marking the first place each correction's original
    /// wording appears. Overlapping or missing spans are left unmarked; the correction
    /// is still listed. The learner's text is never changed.
    static func segments(text: String, corrections: [Correction]) -> [Segment] {
        var marks: [(range: Range<String.Index>, id: UUID, number: Int)] = []
        for (offset, correction) in corrections.enumerated() {
            guard let range = text.range(of: correction.original, options: [.caseInsensitive, .diacriticInsensitive]),
                  !marks.contains(where: { $0.range.overlaps(range) })
            else { continue }
            marks.append((range, correction.id, offset + 1))
        }
        marks.sort { $0.range.lowerBound < $1.range.lowerBound }

        var segments: [Segment] = []
        var cursor = text.startIndex
        func append(_ substring: Substring, id: UUID?, number: Int?) {
            guard !substring.isEmpty else { return }
            segments.append(Segment(id: segments.count, text: String(substring), correctionID: id, number: number))
        }
        for mark in marks {
            append(text[cursor..<mark.range.lowerBound], id: nil, number: nil)
            append(text[mark.range], id: mark.id, number: mark.number)
            cursor = mark.range.upperBound
        }
        append(text[cursor...], id: nil, number: nil)
        return segments
    }
}

/// How the rewrite went compared with the first attempt.
public struct RewriteComparisonViewModel: Equatable, Sendable {
    public struct Row: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var original: String
        public var suggestion: String
        public var outcomeTitle: String
        public var isResolved: Bool
    }

    public let summary: String
    public let rows: [Row]
    public let wordCountText: String

    public init(_ comparison: RewriteComparison) {
        rows = comparison.items.map { item in
            let title = switch item.outcome {
            case .fixed: Strings.WritingPractice.fixed
            case .changed: Strings.WritingPractice.rewrittenAnotherWay
            case .unchanged: Strings.WritingPractice.stillThere
            }
            return Row(id: item.id, original: item.original, suggestion: item.suggestion, outcomeTitle: title, isResolved: item.outcome != .unchanged)
        }
        summary = comparison.items.isEmpty
            ? Strings.WritingPractice.thereWereNoCorrectionsTo
            : Strings.WritingPractice.youDealtWithOfCorrections(comparison.resolvedCount, comparison.items.count)
        wordCountText = Strings.WritingPractice.wordsBeforeNow(comparison.wordCountBefore, comparison.wordCountAfter)
    }
}
