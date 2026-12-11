import Foundation
import Testing
@testable import Domain

@Suite("Daily plan")
struct DailyPlanTests {
    @Test func standardRoutine() {
        let plan = DailyPlanBuilder.plan(availableMinutes: 16)
        #expect(plan.map(\.activity) == [.conversation, .grammar, .listening, .expressionRevision])
        #expect(plan.map(\.minutes) == [5, 3, 5, 3])
    }

    @Test func shortDay() {
        let plan = DailyPlanBuilder.plan(availableMinutes: 10)
        #expect(plan.map(\.activity) == [.conversation, .correction, .recall])
        #expect(DailyPlanBuilder.totalMinutes(plan) == 10)
    }

    @Test(arguments: [7, 8, 10, 12, 15, 16, 20, 30])
    func planFitsAvailableTime(minutes: Int) {
        #expect(DailyPlanBuilder.totalMinutes(DailyPlanBuilder.plan(availableMinutes: minutes)) == minutes)
    }
}

@Suite("Mastery")
struct MasteryTests {
    let evaluator = MasteryEvaluator()
    let day: TimeInterval = 86_400
    let start = Date(timeIntervalSince1970: 1_700_000_000)

    func use(_ mode: ExpressionUseMode, day offset: Double = 0, session: UUID = UUID(), correct: Bool = true) -> ExpressionUse {
        ExpressionUse(sessionID: session, date: start.addingTimeInterval(offset * day), mode: mode, wasCorrect: correct)
    }

    @Test func newWithoutUses() {
        #expect(evaluator.stage(for: []) == .new)
    }

    @Test func readAloudIsNeverMastery() {
        let uses = (0..<10).map { use(.guidedRepetition, day: Double($0)) }
        #expect(evaluator.stage(for: uses) == .guidedRepetition)
    }

    @Test func recallProgresses() {
        #expect(evaluator.stage(for: [use(.guidedRepetition), use(.recall)]) == .independentRecall)
    }

    @Test func threeUnpromptedUsesAcrossDaysIsMastered() {
        let uses = [use(.unprompted, day: 0), use(.unprompted, day: 0), use(.unprompted, day: 3)]
        #expect(evaluator.stage(for: uses) == .mastered)
    }

    @Test func sameSessionDoesNotCountTwice() {
        let session = UUID()
        let uses = [use(.unprompted, day: 0, session: session), use(.unprompted, day: 0, session: session), use(.unprompted, day: 2)]
        #expect(evaluator.stage(for: uses) == .application)
    }

    @Test func needsALaterReview() {
        let uses = [use(.unprompted), use(.unprompted), use(.unprompted)]
        #expect(evaluator.stage(for: uses) == .application)
    }

    @Test func incorrectUsesDoNotCount() {
        let uses = [use(.unprompted, correct: false), use(.unprompted, day: 1, correct: false), use(.unprompted, day: 2, correct: false)]
        #expect(evaluator.stage(for: uses) == .guidedRepetition)
    }
}

@Suite("Scenario catalogue")
struct ScenarioCatalogueTests {
    @Test func everyCategoryHasAScenario() {
        for category in ScenarioCategory.allCases {
            #expect(!ScenarioCatalogue.scenarios(in: category).isEmpty, "\(category) has no scenarios")
        }
    }

    @Test func idsAreUnique() {
        #expect(Set(ScenarioCatalogue.all.map(\.id)).count == ScenarioCatalogue.all.count)
    }

    @Test func recommendationSkipsRecentScenarios() {
        let first = ScenarioCatalogue.all[0]
        #expect(ScenarioCatalogue.recommended(recentScenarioIDs: [first.id]) != first)
    }

    @Test func profileDefaultsToBritishEnglish() {
        #expect(LearningProfile.default.speechLocaleIdentifier == "en-GB")
    }
}

@Suite("Daily plan minimum")
struct DailyPlanMinimumTests {
    @Test func tooLittleTimeIsRaisedToTheMinimum() {
        #expect(DailyPlanBuilder.totalMinutes(DailyPlanBuilder.plan(availableMinutes: 2)) == DailyPlanBuilder.minimumMinutes)
    }
}
