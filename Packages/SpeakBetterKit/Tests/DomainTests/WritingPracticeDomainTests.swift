import Foundation
import Testing
@testable import Domain

private let task = fixture(WritingTaskCatalogue.task(id: "w.b1.weekend"), "w.b1.weekend")

private func feedback(corrections: [Correction] = [], upgrades: [VocabularyUpgrade] = [],
                      scores: [WritingCriterion: RubricLevel] = [.task: .effective]) -> WritingFeedback {
    WritingFeedback(scores: scores, corrections: corrections, upgrades: upgrades, strengths: [], nextSteps: [],
                    modelParagraph: nil, wordCount: 90, source: .onDeviceModel)
}

@Suite("Writing: My English entries from feedback")
struct MyEnglishEntryTests {
    @Test func grammarCorrectionBecomesAMistakeKeepingTheOriginal() {
        let correction = Correction(original: "We discussed about the plan", suggestion: "We discussed the plan",
                                    explanation: "Discuss takes a direct object.", kind: .grammar)
        let entry = MyEnglishEntry(correction: correction, origin: .writing, context: "Weekend news", savedAt: Date())
        #expect(entry.kind == .mistake)
        #expect(entry.category == .grammar)
        #expect(entry.expression.original == "We discussed about the plan")
        #expect(entry.expression.alternative == "We discussed the plan")
        #expect(entry.context == "Weekend news")
    }

    @Test(arguments: [CorrectionKind.naturalness, .register])
    func phrasingAndToneAreExpressionsNotMistakes(kind: CorrectionKind) {
        let correction = Correction(original: "I will check and tell you", suggestion: "I'll have a look and get back to you",
                                    explanation: "", kind: kind)
        #expect(MyEnglishEntry(correction: correction, origin: .writing, context: "", savedAt: Date()).kind == .expression)
    }

    @Test func upgradesAreExpressions() {
        let entry = MyEnglishEntry(upgrade: VocabularyUpgrade(original: "very big", upgrade: "enormous", example: "An enormous queue."),
                                   origin: .writing, context: "", savedAt: Date())
        #expect(entry.kind == .expression)
        #expect(entry.category == nil)
        #expect(entry.expression.alternative == "enormous")
    }

    @Test func sameWordingMatchesIgnoringCaseAndPunctuation() {
        let a = MyEnglishEntry(upgrade: VocabularyUpgrade(original: "Very big!", upgrade: "Enormous", example: ""), origin: .writing, context: "", savedAt: Date())
        let b = MyEnglishEntry(upgrade: VocabularyUpgrade(original: "very big", upgrade: "enormous.", example: ""), origin: .speaking, context: "", savedAt: Date())
        #expect(a.matchKey == b.matchKey)
    }
}

@Suite("Writing: rewrite task")
struct RewriteTaskTests {
    @Test func listsMistakesPhrasingUpgradeWeakestAreaAndFocus() {
        let fb = feedback(
            corrections: [
                Correction(original: "I goed", suggestion: "I went", explanation: "", kind: .grammar),
                Correction(original: "very nice", suggestion: "lovely", explanation: "", kind: .naturalness),
            ],
            upgrades: [VocabularyUpgrade(original: "good", upgrade: "delightful", example: "")],
            scores: [.task: .effective, .organisation: .needsPractice, .vocabulary: .developing])
        let rewrite = RewriteTaskBuilder.make(feedback: fb, task: task, limit: 10)
        #expect(rewrite.checklist[0] == "Fix the mistake you were shown, without looking.")
        #expect(rewrite.checklist[1].contains("very nice"))
        #expect(rewrite.checklist[2].contains("delightful"))
        #expect(rewrite.checklist[3].contains("paragraph"))
        #expect(rewrite.checklist.last == "Try this language: \(task.focus).")
        #expect(rewrite.instruction.contains("email"))
    }

    @Test func isKeptShort() {
        let corrections = (1...6).map { Correction(original: "x\($0)", suggestion: "y\($0)", explanation: "", kind: .naturalness) }
        let rewrite = RewriteTaskBuilder.make(feedback: feedback(corrections: corrections, upgrades: [VocabularyUpgrade(original: "a", upgrade: "b", example: "")],
                                                                 scores: [.grammar: .needsPractice]), task: task, limit: 3)
        #expect(rewrite.checklist.count == 3)
    }
}

@Suite("Writing: comparing the rewrite with the first attempt")
struct RewriteComparisonTests {
    @Test func classifiesEachCorrectionFromTheText() {
        let first = "Last weekend I goed to Brighton. We discussed about the trip. It was very nice."
        let fb = feedback(corrections: [
            Correction(original: "I goed", suggestion: "I went", explanation: "", kind: .grammar),
            Correction(original: "discussed about the trip", suggestion: "discussed the trip", explanation: "", kind: .grammar),
            Correction(original: "very nice", suggestion: "lovely", explanation: "", kind: .naturalness),
        ])
        let rewrite = "Last weekend I went to Brighton. We talked about the trip. It was very nice indeed."
        let comparison = RewriteComparison(firstAttempt: first, firstFeedback: fb, rewrite: rewrite)
        #expect(comparison.items.map(\.outcome) == [.fixed, .changed, .unchanged])
        #expect(comparison.resolvedCount == 2)
        #expect(comparison.wordCountBefore == 15)
        #expect(comparison.wordCountAfter == 16)
    }

    @Test func removingWordsIsOnlyFixedWhenTheyAreGone() {
        let fb = feedback(corrections: [Correction(original: "discussed about", suggestion: "discussed", explanation: "", kind: .grammar)])
        #expect(RewriteComparison(firstAttempt: "", firstFeedback: fb, rewrite: "We discussed about it.").items[0].outcome == .unchanged)
        #expect(RewriteComparison(firstAttempt: "", firstFeedback: fb, rewrite: "We discussed it.").items[0].outcome == .fixed)
    }

    @Test func addingWordsCountsAsFixedEvenThoughTheOriginalIsInside() {
        let fb = feedback(corrections: [Correction(original: "the meeting", suggestion: "the meeting on Monday", explanation: "", kind: .vocabulary)])
        #expect(RewriteComparison(firstAttempt: "", firstFeedback: fb, rewrite: "See you at the meeting on Monday.").items[0].outcome == .fixed)
        #expect(RewriteComparison(firstAttempt: "", firstFeedback: fb, rewrite: "See you at the meeting.").items[0].outcome == .unchanged)
    }
}
