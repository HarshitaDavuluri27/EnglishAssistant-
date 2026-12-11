import Foundation
import Testing
@testable import Domain
@testable import Features

private func conversation(questions: [String], details: Int, rubric: RubricLevel = .effective,
                          source: FeedbackSource = .builtInRules) -> ConversationFeedback {
    ConversationFeedback(questionsAsked: questions, detailCount: details, wordCount: 40, rubric: rubric, moments: [],
                         strengths: ["Warm greeting"], betterReply: "Lovely, thanks. How was yours?",
                         retryFocus: "ask one question back", level: .b1, source: source)
}

private func answer(answered: Bool?, usedFocus: Bool?, rubric: RubricLevel = .developing,
                    corrections: [Correction] = [], source: FeedbackSource = .onDeviceModel) -> AnswerFeedback {
    AnswerFeedback(answersTheQuestion: answered, usedFocus: usedFocus, corrections: corrections, upgrades: [],
                   improvedAnswer: "I have lived here for two years.", comment: "Clear answer.", rubric: rubric, source: source)
}

@Suite("Coaching: what the conversation card says")
struct ConversationPresentationTests {
    @Test func noQuestionsBack() {
        let card = ConversationPresentation(conversation(questions: [], details: 1))
        #expect(card.questionsText == "No questions back to them")
        #expect(card.detailText == "1 specific detail")
    }

    @Test func oneQuestionIsQuoted() {
        let card = ConversationPresentation(conversation(questions: ["How about you?"], details: 3))
        #expect(card.questionsText == "1 question back: \u{201C}How about you?\u{201D}")
        #expect(card.detailText == "3 specific details")
    }

    @Test func severalQuestionsAreCounted() {
        let card = ConversationPresentation(conversation(questions: ["a?", "b?", "c?"], details: 0))
        #expect(card.questionsText == "3 questions back")
    }

    @Test(arguments: [(RubricLevel.needsPractice, false), (.developing, false), (.effective, true), (.strong, true)])
    func ratingIsPositiveFromEffective(rubric: RubricLevel, positive: Bool) {
        let card = ConversationPresentation(conversation(questions: [], details: 0, rubric: rubric))
        #expect(card.ratingIsPositive == positive)
        #expect(card.ratingTitle == "Keeping the conversation going: \(rubric.title)")
    }

    @Test func sourceSaysWhoGaveTheFeedback() {
        let model = ConversationPresentation(conversation(questions: [], details: 0, source: .onDeviceModel))
        let rules = ConversationPresentation(conversation(questions: [], details: 0, source: .builtInRules))
        #expect(model.sourceText != rules.sourceText)
        #expect(model.sourceText.contains("Apple Intelligence"))
    }
}

@Suite("Coaching: what the answer card says")
struct AnswerPresentationTests {
    @Test func focusUsedAndMissedReadDifferently() {
        #expect(AnswerPresentation(answer(answered: true, usedFocus: true), focus: "the present perfect").focusText
                == "You used the present perfect.")
        #expect(AnswerPresentation(answer(answered: true, usedFocus: false), focus: "the present perfect").focusText
                == "Try to use the present perfect next time.")
        #expect(AnswerPresentation(answer(answered: true, usedFocus: nil), focus: "x").focusText == nil)
    }

    @Test func correctionsKeepTheirKindAndWording() throws {
        let correction = Correction(original: "I goed", suggestion: "I went", explanation: "Past of go.", kind: .grammar)
        let card = AnswerPresentation(answer(answered: true, usedFocus: nil, corrections: [correction]), focus: "x")
        let row = try #require(card.corrections.first)
        #expect(row.original == "I goed")
        #expect(row.suggestion == "I went")
        #expect(row.kind == CorrectionKind.grammar.title)
    }
}

@Suite("Learn: answer feedback checks")
struct AnswerFeedbackViewModelTests {
    @Test func checksListWhatWasAndWasntDone() {
        let feedback = AnswerFeedbackViewModel(answer(answered: false, usedFocus: true), focus: "since")
        #expect(feedback.checks == ["Doesn't quite answer the question", "Uses since"])
    }

    @Test func unknownChecksAreLeftOut() {
        #expect(AnswerFeedbackViewModel(answer(answered: nil, usedFocus: nil), focus: "since").checks.isEmpty)
    }

    @Test func ratingAndSource() {
        let strong = AnswerFeedbackViewModel(answer(answered: true, usedFocus: true, rubric: .strong), focus: "x")
        #expect(strong.isPositive)
        #expect(strong.rubricTitle == "Strong")
        #expect(strong.sourceText.contains("Apple Intelligence"))
        let weak = AnswerFeedbackViewModel(answer(answered: true, usedFocus: true, rubric: .developing, source: .builtInRules), focus: "x")
        #expect(weak.isPositive == false)
        #expect(weak.sourceText.contains("Built-in"))
    }
}

@Suite("Writing: rewrite comparison")
struct RewriteComparisonViewModelTests {
    private let first = "Last weekend I goed to Brighton. We discussed about the trip. It was very nice."
    private let corrections = [
        Correction(original: "I goed", suggestion: "I went", explanation: "", kind: .grammar),
        Correction(original: "discussed about the trip", suggestion: "discussed the trip", explanation: "", kind: .grammar),
        Correction(original: "very nice", suggestion: "lovely", explanation: "", kind: .naturalness),
    ]

    @Test func countsWhatWasDealtWith() {
        let rewrite = "Last weekend I went to Brighton. We talked about the trip. It was very nice indeed."
        let vm = RewriteComparisonViewModel(RewriteComparison(firstAttempt: first, firstFeedback: writingFeedback(corrections), rewrite: rewrite))
        #expect(vm.summary == "You dealt with 2 of 3 corrections from memory.")
        #expect(vm.wordCountText == "15 words before, 16 now.")
        #expect(vm.rows.map(\.outcomeTitle) == ["Fixed", "Rewritten another way", "Still there"])
        #expect(vm.rows.map(\.isResolved) == [true, true, false])
    }

    @Test func nothingToFix() {
        let vm = RewriteComparisonViewModel(RewriteComparison(firstAttempt: first, firstFeedback: writingFeedback([]), rewrite: first))
        #expect(vm.rows.isEmpty)
        #expect(vm.summary.isEmpty == false)
    }
}

@Suite("Text: every screen string comes from Localizable.strings")
struct StringsFileTests {
    private var table: [String: String] {
        get throws {
            let url = try #require(Bundle.module.url(forResource: "Localizable", withExtension: "strings"))
            let data = try Data(contentsOf: url)
            return try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String])
        }
    }

    @Test func everyKeyHasText() throws {
        let table = try table
        #expect(table.count > 300)
        #expect(table.values.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty })
    }

    @Test func plainKeysResolveToTheirText() {
        #expect(Strings.Tabs.today == "Today")
        #expect(Strings.Reminders.done == "Done")
    }

    @Test func placeholdersAreFilledInOrder() {
        #expect(Strings.WritingPractice.wordsBeforeNow(80, 95) == "80 words before, 95 now.")
        #expect(Strings.Today.practisedToday(2) == "2 practised today")
    }

    @Test func noPlaceholderIsLeftUnfilled() throws {
        // A value's placeholders must run {0}, {1}… with no gaps, or an argument would be dropped.
        for (key, value) in try table {
            let numbers = value.matches(of: /\{(\d+)\}/).compactMap { Int($0.output.1) }
            #expect(Set(numbers) == Set(0..<Set(numbers).count), "\(key) has a gap in its placeholders")
        }
    }
}

private func writingFeedback(_ corrections: [Correction]) -> WritingFeedback {
    WritingFeedback(scores: [.task: .effective], corrections: corrections, upgrades: [], strengths: [], nextSteps: [],
                    modelParagraph: nil, wordCount: 15, source: .onDeviceModel)
}
