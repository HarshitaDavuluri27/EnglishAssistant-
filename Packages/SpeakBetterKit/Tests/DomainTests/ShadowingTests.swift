import Foundation
import Testing
@testable import Domain

@Suite("Shadowing: British phrasebook")
struct BritishPhrasebookTests {
    let book = BritishPhrasebook()

    @Test func findsPhrasesAndQuotesTheLearnersWords() {
        let corrections = book.corrections(in: "I went to Brighton On The Weekend with my cousin sister.")
        #expect(corrections.map(\.suggestion) == ["cousin", "at the weekend"])
        #expect(corrections.map(\.original).contains("On The Weekend"))
        #expect(corrections.allSatisfy { !$0.explanation.isEmpty })
    }

    @Test func improvesTheWholeAnswer() {
        #expect(book.improve("I have a doubt about the plan.") == "I've got a question about the plan.")
        #expect(book.improve("On the weekend we discussed about the trip.") == "At the weekend we discussed the trip.")
    }

    @Test func contractsOnlyInsideAClause() {
        #expect(book.improve("I am happy. Yes, I am.") == "I'm happy. Yes, I am.")
        #expect(book.improve("It is lovely, but that is what it is.") == "It's lovely, but that's what it is.")
    }

    @Test func leavesNaturalEnglishAlone() {
        let text = "Morning! We went to the coast at the weekend. How about you?"
        #expect(book.corrections(in: text).isEmpty)
        #expect(book.improve(text) == text)
    }

    @Test func matchesWholeWordsOnly() {
        #expect(book.corrections(in: "Our weekend on weekends is busy").isEmpty)
    }
}

@Suite("Shadowing: script")
struct ShadowingScriptTests {
    let transcript = "I went to the seaside on the weekend."

    @Test func builtInScriptFixesPhrasesAndAddsAQuestionBack() {
        let conversation = RuleBasedConversationCoach.evaluate(transcript: transcript, level: .b1)
        let script = ShadowingScript.make(transcript: transcript, answer: nil, conversation: conversation)
        #expect(script.source == .builtInRules)
        #expect(script.improved == "I went to the seaside at the weekend. How about you? Did you do anything nice?")
        #expect(script.corrections.map(\.suggestion) == ["at the weekend"])
        #expect(!script.isUnchanged)
    }

    @Test func modelWordingComesFirstAndKeepsItsCorrections() {
        let answer = AnswerFeedback(
            answersTheQuestion: true, usedFocus: nil,
            corrections: [Correction(original: "went to the seaside", suggestion: "went down to the seaside", explanation: "More natural.", kind: .naturalness)],
            upgrades: [], improvedAnswer: "I went down to the seaside on the weekend. It was lovely.",
            comment: "", rubric: .effective, source: .onDeviceModel)
        let script = ShadowingScript.make(transcript: transcript, answer: answer, conversation: nil)
        #expect(script.source == .onDeviceModel)
        // The phrasebook still applies British usage to the model's wording.
        #expect(script.improved == "I went down to the seaside at the weekend. It was lovely.")
        #expect(script.corrections.map(\.suggestion) == ["went down to the seaside", "at the weekend"])
    }

    @Test func builtInAnswerCheckIsNotTreatedAsAModelRewrite() {
        let rules = AnswerFeedback(answersTheQuestion: nil, usedFocus: nil, corrections: [], upgrades: [],
                                   improvedAnswer: "Something else entirely.", comment: "", rubric: .developing, source: .builtInRules)
        let script = ShadowingScript.make(transcript: "Hello there, how are you?", answer: rules, conversation: nil)
        #expect(script.source == .builtInRules)
        #expect(script.improved == "Hello there, how are you?")
        #expect(script.isUnchanged)
    }

    @Test func duplicateSuggestionsAreListedOnce() {
        let answer = AnswerFeedback(
            answersTheQuestion: true, usedFocus: nil,
            corrections: [Correction(original: "on the weekend", suggestion: "at the weekend", explanation: "British usage.", kind: .grammar)],
            upgrades: [], improvedAnswer: nil, comment: "", rubric: .effective, source: .onDeviceModel)
        let script = ShadowingScript.make(transcript: transcript, answer: answer, conversation: nil)
        #expect(script.corrections.count == 1)
    }

    @Test func generalDeadEndAdviceIsNotAPhraseToSave() {
        let conversation = RuleBasedConversationCoach.evaluate(transcript: "Yes, fine.", level: .b1)
        #expect(conversation.moments.contains { $0.issue == .deadEnd })
        let script = ShadowingScript.make(transcript: "Yes, fine.", answer: nil, conversation: conversation)
        #expect(script.corrections.isEmpty)
    }
}

@Suite("Shadowing: comparing attempts")
struct WordingMatchTests {
    @Test func countsTargetWordsSaidInOrder() {
        let match = WordingMatch(spoken: "Erm, I've got a question about plan", target: "I've got a question about the plan.")
        #expect(match.matchedWords == 6)
        #expect(match.targetWords == 7)
        #expect(match.missedWords == ["the"])
        #expect(match.percent == 86)
    }

    @Test func silenceMatchesNothing() {
        let match = WordingMatch(spoken: "", target: "At the weekend")
        #expect(match.percent == 0)
        #expect(match.missedWords == ["at", "the", "weekend"])
    }

    @Test func wordingRowShowsTheImprovement() {
        let row = AttemptComparison.wordingRow(first: "I went on the weekend", retry: "I went to the seaside at the weekend",
                                               target: "I went to the seaside at the weekend")
        #expect(row.change == .better)
        #expect(row.after == "100%")
        #expect(AttemptComparison.wordingRow(first: nil, retry: "a", target: "a").change == .unknown)
    }
}

@Suite("Shadowing: My English")
struct ExpressionLibraryTests {
    let correction = Correction(original: "on the weekend", suggestion: "at the weekend", explanation: "British usage.", kind: .naturalness)

    @Test func savingTheSameBetterWordingTwiceKeepsOne() {
        let first = ExpressionLibrary.expression(for: correction, existing: [])
        #expect(first.original == "on the weekend")
        #expect(first.alternative == "at the weekend")
        let again = ExpressionLibrary.expression(for: correction, existing: [first])
        #expect(again.id == first.id)
        #expect(ExpressionLibrary.contains(correction, in: [first]))
    }

    @Test func repeatingAfterTheVoiceIsGuidedRepetitionNotMastery() {
        var expression = ExpressionLibrary.expression(for: correction, existing: [])
        for day in 0..<4 {
            let date = Date(timeIntervalSince1970: Double(day) * 86_400)
            expression.uses.append(ExpressionLibrary.use(of: expression, in: "We went out at the weekend", sessionID: UUID(), date: date))
        }
        #expect(expression.uses.allSatisfy { $0.mode == .guidedRepetition && $0.wasCorrect })
        #expect(expression.stage == .guidedRepetition)
    }

    @Test func aRetryWithoutThePhraseIsNotCorrect() {
        let expression = ExpressionLibrary.expression(for: correction, existing: [])
        #expect(!ExpressionLibrary.use(of: expression, in: "We went out on Saturday", sessionID: UUID(), date: Date()).wasCorrect)
    }
}
