import Foundation
import Testing
@testable import Domain

@Suite("C1 to C2 challenges")
struct ChallengeTasksTests {
    @Test func everyKindHasSeveralOriginalSituations() {
        for kind in ChallengeKind.allCases {
            let situations = ChallengeIngredients.situations(for: kind)
            #expect(situations.count >= 5)
            #expect(Set(situations.map(\.task)).count == situations.count)
            #expect(!kind.defaultKeywords.isEmpty)
        }
    }

    @Test func challengesAreAlwaysPitchedAtC1OrAbove() {
        #expect(ChallengeRequest(kind: .nuance, level: .b1, seed: 1).targetLevel == .c1)
        #expect(ChallengeRequest(kind: .debate, level: .b1, seed: 1).targetLevel == .c2)
        #expect(ChallengeRequest(kind: .register, level: .c2, seed: 1).targetLevel == .c2)
    }

    @Test func aMissingKindIsChosenFromTheSeed() {
        let kinds = Set((1...40).map { ChallengeRequest(level: .b1, seed: UInt64($0)).resolvedKind })
        #expect(kinds.count == ChallengeKind.allCases.count)
        #expect(ChallengeRequest(level: .b1, seed: 9).resolvedKind == ChallengeRequest(level: .b2, seed: 9).resolvedKind)
    }

    @Test func offlineChallengeIsACheckedChallengeScenario() async throws {
        let request = ChallengeRequest(kind: .idioms, level: .b1, seed: 42)
        let scenario = try await OfflineChallengeGenerator().challenge(for: request)
        #expect(scenario.category == .challenge)
        #expect(scenario.coaching == .languageCheck)
        #expect(scenario.level == .c2)
        #expect(scenario.focus == ChallengeKind.idioms.focus)
        #expect(scenario.focusKeywords == ChallengeKind.idioms.defaultKeywords)
        #expect(scenario.origin == .generated(.builtInRules))
        #expect(ChallengeIngredients.situations(for: .idioms).contains { $0.task == scenario.prompt })
        // Same seed, same task: repeatable in tests, varied in the app.
        #expect(try await OfflineChallengeGenerator().challenge(for: request) == scenario)
    }

    @Test func offlineChallengesVaryWithTheSeed() async throws {
        var prompts = Set<String>()
        for seed in 1...30 {
            prompts.insert(try await OfflineChallengeGenerator().challenge(for: ChallengeRequest(kind: .debate, level: .c1, seed: UInt64(seed))).prompt)
        }
        #expect(prompts.count >= 4)
    }

    @Test func modelDraftIsCleanedUp() throws {
        let draft = ChallengeDraft(
            title: "  The pub quiz  ",
            task: "Your team lost the pub quiz by one point after a disputed answer. Tell a friend about it with two idioms.",
            tip: "",
            keyPhrases: ["\u{201C}sore loser\u{201D}", "sore loser", " ", "a very long phrase that is far too long to count"])
        let scenario = try draft.validated(for: ChallengeRequest(kind: .idioms, level: .b1, seed: 3))
        #expect(scenario.title == "The pub quiz")
        #expect(scenario.tip == ChallengeKind.idioms.tip)
        #expect(scenario.focusKeywords == ["sore loser"])
        #expect(scenario.origin == .generated(.onDeviceModel))
        #expect(scenario.answerContext.focus == ChallengeKind.idioms.focus)
    }

    @Test func draftWithoutPhrasesFallsBackToTheKindsOwn() throws {
        let draft = ChallengeDraft(title: "", task: "Explain to your landlord, then to your flatmate, why the rent will be late this month.",
                                   tip: "Be polite.", keyPhrases: [])
        let scenario = try draft.validated(for: ChallengeRequest(kind: .register, level: .b1, seed: 3))
        #expect(scenario.title == ChallengeKind.register.title)
        #expect(scenario.focusKeywords == ChallengeKind.register.defaultKeywords)
    }

    @Test func unusableDraftsAreRejected() {
        let request = ChallengeRequest(kind: .nuance, level: .b1, seed: 1)
        #expect(throws: LanguageModelError.invalidResponse) {
            try ChallengeDraft(title: "Hi", task: "Say hello.", tip: "", keyPhrases: []).validated(for: request)
        }
        let rambling = Array(repeating: "word", count: 120).joined(separator: " ")
        #expect(throws: LanguageModelError.invalidResponse) {
            try ChallengeDraft(title: "Long", task: rambling, tip: "", keyPhrases: []).validated(for: request)
        }
    }
}
