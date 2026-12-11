import Foundation
import Testing
@testable import Domain

@Suite("Small talk: fresh scenarios")
struct SmallTalkTests {
    @Test func sameSeedGivesTheSameRecipe() {
        let a = ScenarioRecipe(request: ScenarioRequest(level: .b1, seed: 42))
        let b = ScenarioRecipe(request: ScenarioRequest(level: .b1, seed: 42))
        #expect(a == b)
    }

    @Test func differentSeedsGiveVariety() {
        let recipes = (1...30).map { ScenarioRecipe(request: ScenarioRequest(level: .c1, seed: UInt64($0) * 7_919)) }
        #expect(Set(recipes.map(\.setting.place)).count > 5)
        #expect(Set(recipes.map(\.topic.name)).count > 5)
    }

    @Test func topicsSuitTheLevel() {
        for seed in 1...50 {
            let recipe = ScenarioRecipe(request: ScenarioRequest(level: .b1, seed: UInt64(seed)))
            #expect(recipe.topic.minimumLevel <= .b1)
        }
    }

    @Test func categoryChoiceIsRespected() {
        for seed in 1...20 {
            let recipe = ScenarioRecipe(request: ScenarioRequest(level: .b1, category: .britishLife, seed: UInt64(seed)))
            #expect(recipe.setting.category == .britishLife)
        }
    }

    @Test func britishCultureIsIncluded() {
        let places = SmallTalkIngredients.settings.map(\.place).joined(separator: " ")
        #expect(places.contains("pub") && places.contains("queue") && places.contains("kitchen"))
        #expect(SmallTalkIngredients.topics.contains { $0.name == "the weather" })
        #expect(ScenarioCatalogue.scenarios(in: .britishLife).count >= 4)
        #expect(ScenarioCatalogue.scenarios(in: .britishLife).allSatisfy { $0.culturalNote != nil })
    }

    @Test func offlineScenarioIsCompleteAndPitchedAtTheLevel() async throws {
        let recipe = ScenarioRecipe(request: ScenarioRequest(level: .c1, seed: 99))
        let scenario = try await OfflineScenarioGenerator().scenario(for: recipe)
        #expect(scenario.level == .c1)
        #expect(scenario.origin == .generated(.builtInRules))
        #expect(recipe.topic.openers.contains(scenario.prompt))
        #expect(scenario.tip == LevelTips.conversationTip(for: .c1))
        #expect(scenario.setting?.contains(recipe.setting.person) == true)
        #expect(scenario.coaching == .conversation)
    }

    @Test func modelDraftIsCheckedBeforeUse() throws {
        let recipe = ScenarioRecipe(request: ScenarioRequest(level: .b2, seed: 5))
        let good = try ScenarioDraft(title: "Rainy commute", openingLine: "Soaked again! Do you ever just give up on umbrellas?",
                                     tip: "", culturalNote: "").validated(for: recipe)
        #expect(good.origin == .generated(.onDeviceModel))
        #expect(good.tip == LevelTips.conversationTip(for: .b2), "empty tip falls back")
        #expect(good.culturalNote == recipe.setting.culturalNote)
        #expect(throws: LanguageModelError.invalidResponse) {
            try ScenarioDraft(title: "x", openingLine: "Hi", tip: "", culturalNote: "").validated(for: recipe)
        }
    }

    @Test func challengesCoverTheC2Skills() {
        let challenges = ScenarioCatalogue.scenarios(in: .challenge)
        #expect(challenges.count >= 6)
        #expect(challenges.allSatisfy { $0.coaching == .languageCheck && $0.focus != nil && ($0.level ?? .b1) >= .c1 })
        #expect(challenges.contains { $0.level == .c2 })
    }

    @Test func coachingStyleFollowsTheScenario() {
        #expect(ScenarioCatalogue.scenario(id: "smalltalk.weekend")?.coaching == .conversation)
        #expect(ScenarioCatalogue.scenario(id: "delivery.news")?.coaching == CoachingStyle.none)
        #expect(ScenarioCatalogue.scenario(id: "free.morning")?.coaching == CoachingStyle.none)
    }
}

@Suite("Conversation: measured signals")
struct ConversationSignalTests {
    @Test func findsQuestionsWithAndWithoutPunctuation() {
        #expect(ConversationSignals(transcript: "It was lovely. How about you?").questions == ["How about you?"])
        #expect(ConversationSignals(transcript: "It was lovely. what about you").questions.count == 1)
        #expect(ConversationSignals(transcript: "Cold today, isn't it").questions.count == 1)
        #expect(ConversationSignals(transcript: "It was lovely.").questions.isEmpty)
    }

    @Test func spotsAClosedOpening() {
        #expect(ConversationSignals(transcript: "Yes, it was fine.").closedOpening == "Yes, it was fine.")
        #expect(ConversationSignals(transcript: "Yes, we went to Brighton for the day with my sister.").closedOpening == nil)
    }

    @Test func countsSpecificDetails() {
        let signals = ConversationSignals(transcript: "We went to Brighton on Saturday because it was sunny. We stayed 3 hours.")
        // Brighton, Saturday, because, 3.
        #expect(signals.detailCount == 4)
        #expect(ConversationSignals(transcript: "It was nice.").detailCount == 0)
    }
}

@Suite("Conversation: dead ends and curiosity")
struct RuleBasedConversationCoachTests {
    @Test func aDeadEndIsFlaggedWithTheLearnersOwnWords() {
        let feedback = RuleBasedConversationCoach.evaluate(transcript: "Yes, it was fine.", level: .b1)
        let issues = feedback.moments.map(\.issue)
        #expect(issues.contains(.deadEnd))
        #expect(issues.contains(.noFollowUpQuestion))
        #expect(issues.contains(.missedDetail))
        #expect(feedback.moments.first { $0.issue == .deadEnd }?.quote == "Yes, it was fine.")
        #expect(feedback.rubric == .needsPractice)
        #expect(feedback.source == .builtInRules)
        #expect(feedback.retryFocus.contains("detail"))
    }

    @Test func aCuriousAnswerIsRewarded() {
        let text = "Yes, it was lovely, actually. We drove down to Brighton on Saturday because the forecast was good, "
            + "and we had fish and chips on the pier with my sister. Have you been there?"
        let feedback = RuleBasedConversationCoach.evaluate(transcript: text, level: .b1)
        #expect(feedback.moments.isEmpty)
        #expect(feedback.rubric == .strong)
        #expect(feedback.questionsAsked == ["Have you been there?"])
        #expect(!feedback.strengths.isEmpty)
    }

    @Test func aShortQuestionWithoutDetailIsOnlyDeveloping() {
        let feedback = RuleBasedConversationCoach.evaluate(transcript: "Not much. You?", level: .b1)
        #expect(feedback.rubric == .developing)
        #expect(feedback.moments.contains { $0.issue == .missedDetail })
    }

    @Test func higherLevelsExpectMore() {
        // 16 words with a question: enough at B1, too little at C1.
        let text = "It was good, we went to the coast because it was sunny and warm. How about you?"
        #expect(RuleBasedConversationCoach.evaluate(transcript: text, level: .b1).rubric == .effective)
        #expect(RuleBasedConversationCoach.evaluate(transcript: text, level: .c1).rubric == .developing)
        #expect(ConversationExpectations.for(.c1).minimumWords > ConversationExpectations.for(.b1).minimumWords)
    }
}

@Suite("Conversation: the on-device model's answer is checked")
struct ConversationDraftTests {
    let transcript = "Yes, it was fine. I stayed at home."

    @Test func inventedQuotesAreDropped() {
        let draft = ConversationDraft(rubric: 2, moments: [
            .init(issue: "deadEnd", quote: "Yes, it was fine.", explanation: "Closed.", betterExample: "It was lovely, actually."),
            .init(issue: "deadEnd", quote: "I hated every minute", explanation: "x", betterExample: "y"),
        ], strengths: [], betterReply: "It was lovely, actually. I had a lazy day. How about you?", retryFocus: "Ask back.")
        let feedback = draft.validated(transcript: transcript, level: .b1)
        #expect(feedback.moments.filter { $0.issue == .deadEnd }.map(\.quote) == ["Yes, it was fine."])
        #expect(feedback.source == .onDeviceModel)
        #expect(feedback.betterReply?.hasSuffix("How about you?") == true)
    }

    @Test func aMissingQuestionIsAlwaysShownAndCapsTheGrade() {
        let draft = ConversationDraft(rubric: 4, moments: [], strengths: ["Clear."], betterReply: "", retryFocus: "")
        let feedback = draft.validated(transcript: transcript, level: .b1)
        #expect(feedback.moments.contains { $0.issue == .noFollowUpQuestion })
        #expect(feedback.rubric == .developing)
        #expect(feedback.betterReply == nil)
        #expect(!feedback.retryFocus.isEmpty)
    }

    @Test func theModelCantClaimNoQuestionWhenOneWasAsked() {
        let draft = ConversationDraft(rubric: 3, moments: [
            .init(issue: "noFollowUpQuestion", quote: "", explanation: "No question.", betterExample: "How about you?"),
        ], strengths: [], betterReply: "", retryFocus: "")
        let feedback = draft.validated(transcript: "It was lovely. How about you?", level: .b1)
        #expect(feedback.moments.isEmpty)
        #expect(feedback.questionsAsked == ["How about you?"])
    }

    @Test func unknownIssuesAndOutOfRangeGradesAreHandled() {
        let draft = ConversationDraft(rubric: 9, moments: [
            .init(issue: "pronunciation", quote: "", explanation: "x", betterExample: "y"),
        ], strengths: [], betterReply: "", retryFocus: "")
        let feedback = draft.validated(transcript: "It was lovely. How about you?", level: .b1)
        #expect(feedback.moments.isEmpty)
        #expect(feedback.rubric == .strong)
    }
}

@Suite("Shared: quotes, providers and feedback checks")
struct SharedCoachingTests {
    @Test func quotesMatchIgnoringCaseAndPunctuation() {
        #expect(QuoteMatcher.text("Yes, it was FINE!", contains: "it was fine"))
        #expect(QuoteMatcher.text("I’m tired", contains: "I'm tired"))
        #expect(!QuoteMatcher.text("It was fine", contains: "was fin"), "whole words only")
        #expect(!QuoteMatcher.text("anything", contains: ""))
    }

    struct Failing: ScenarioGenerator {
        func scenario(for recipe: ScenarioRecipe) async throws -> Scenario { throw LanguageModelError.unavailable(.notEnabled) }
    }

    @Test func preferredFallsBackWhenTheModelFails() async throws {
        let recipe = ScenarioRecipe(request: ScenarioRequest(level: .b1, seed: 1))
        let preferred = Preferred<any ScenarioGenerator>(primary: Failing(), fallback: OfflineScenarioGenerator())
        let scenario = try await preferred.run { try await $0.scenario(for: recipe) }
        #expect(scenario.origin == .generated(.builtInRules))
    }

    @Test func correctionsMustQuoteTheTextAndChangeSomething() {
        let text = "I have went to London yesterday."
        let kept = FeedbackValidation.corrections([
            CorrectionDraft(original: "have went", suggestion: "went", explanation: "Past simple with yesterday.", kind: "grammar"),
            CorrectionDraft(original: "London", suggestion: "London", explanation: "", kind: "grammar"),
            CorrectionDraft(original: "Paris", suggestion: "Rome", explanation: "", kind: "vocabulary"),
            CorrectionDraft(original: "have went", suggestion: "went", explanation: "duplicate", kind: "Word Order"),
        ], in: text)
        #expect(kept.map(\.original) == ["have went"])
        #expect(kept.first?.kind == .grammar)
    }

    @Test func builtInAnswerCheckIsHonestAboutGrammar() async throws {
        let context = AnswerContext(prompt: "q", focus: "the present perfect", focusKeywords: ["have been"], mode: .spoken, level: .b1)
        let feedback = try await RuleBasedAnswerChecker().check(answer: "I have been to Wales twice and I loved the mountains there.", context: context)
        #expect(feedback.usedFocus == true)
        #expect(feedback.rubric <= .developing)
        #expect(feedback.comment.contains("Apple Intelligence"))
        #expect(feedback.source == .builtInRules)
    }

    @Test func modelAnswerThatMissesTheQuestionIsCapped() {
        let feedback = AnswerDraft(answersTheQuestion: false, usedFocus: true, corrections: [], upgrades: [],
                                   improvedAnswer: "", comment: "Nice.", rubric: 4).validated(answer: "Hello there")
        #expect(feedback.rubric == .developing)
        #expect(feedback.improvedAnswer == nil)
    }
}
