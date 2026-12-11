import Foundation
import Testing
@testable import Domain

private let day: TimeInterval = 86_400
private let start = Date(timeIntervalSince1970: 1_800_000_000)
private var utc: Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = .gmt
    return c
}

private func result(_ rubric: RubricLevel, daysAgo: Double, skill: LanguageSkill = .speaking, level: CEFRLevel = .b1,
                    kind: PracticeKind = .conversation, source: FeedbackSource = .onDeviceModel) -> PracticeResult {
    PracticeResult(date: start.addingTimeInterval(-daysAgo * day), skill: skill, level: level, kind: kind,
                   rubric: rubric, source: source, title: "t")
}

@Suite("Levels: CEFR steps and descriptors")
struct CEFRLevelTests {
    @Test func levelsStepUpToC2AndStop() {
        #expect(CEFRLevel.b1.next == .b2)
        #expect(CEFRLevel.c1.next == .c2)
        #expect(CEFRLevel.c2.next == nil)
        #expect(CEFRLevel.a1.previous == nil)
        #expect(CEFRLevel.b1.steps(to: .c2) == 3)
        #expect(CEFRLevel.b1.title == "B1 Intermediate")
    }

    @Test func everyLevelAndSkillHasADescriptionAndStretchGoals() {
        for level in CEFRLevel.allCases {
            #expect(!LevelDescriptors.stretchGoals(for: level).isEmpty)
            for skill in LanguageSkill.allCases {
                #expect(!LevelDescriptors.description(of: level, for: skill).isEmpty)
            }
        }
    }

    @Test func rubricMapsToScoresAndBack() {
        #expect(RubricLevel.allCases.map(\.title) == ["Needs practice", "Developing", "Effective", "Strong"])
        for rubric in RubricLevel.allCases {
            #expect(RubricLevel(score: rubric.score) == rubric)
        }
        #expect(RubricLevel(score: -1) == .needsPractice)
        #expect(RubricLevel(score: 5) == .strong)
    }
}

@Suite("Levels: learner profile")
struct ProfileLevelTests {
    @Test func defaultsToB1WorkingTowardsC2() {
        let profile = LearningProfile.default
        #expect(profile.targetLevel == .c2)
        #expect(LanguageSkill.allCases.allSatisfy { profile.level(for: $0) == .b1 })
        #expect(!profile.hasChosenLevels)
    }

    @Test func eachSkillHasItsOwnLevel() {
        var profile = LearningProfile.default
        profile.skillLevels = [.speaking: .b1, .listening: .b2, .writing: .b1]
        #expect(profile.level(for: .listening) == .b2)
        #expect(profile.hasChosenLevels)
    }

    @Test func profilesFromTheFirstVersionStillLoad() throws {
        // Saved by phase 1: no levels, target, reminders or level check.
        let old = #"{"displayName":"","goals":["smallTalk"],"preferredRegister":"everyday","dailyMinutes":10,"weakAreas":[],"#
            + #""speechLocaleIdentifier":"en-GB","hasCompletedOnboarding":false}"#
        let profile = try JSONDecoder().decode(LearningProfile.self, from: Data(old.utf8))
        #expect(profile.dailyMinutes == 10)
        #expect(profile.targetLevel == .c2)
        #expect(profile.skillLevels.isEmpty)
        #expect(profile.reminders == ReminderSettings())
    }

    @Test func levelsRemindersAndChecksSurviveARoundTrip() throws {
        var profile = LearningProfile.default
        profile.skillLevels = [.speaking: .b2, .writing: .c1]
        profile.targetLevel = .c1
        profile.lastLevelCheck = start
        profile.reminders = ReminderSettings(isEnabled: true, hour: 8, minute: 30, nudgeAfterMissedDay: false)
        let decoded = try JSONDecoder().decode(LearningProfile.self, from: JSONEncoder().encode(profile))
        #expect(decoded == profile)
    }
}

@Suite("Levels: progression needs consistent evidence")
struct LevelProgressPolicyTests {
    let policy = LevelProgressPolicy()

    @Test func sixGoodResultsOverThreeDaysSuggestMovingUp() {
        let results = (0..<6).map { result(.effective, daysAgo: Double($0 % 3)) }
        let progress = policy.progress(for: .speaking, at: .b1, results: results, calendar: utc)
        #expect(progress.suggestion == .readyToMoveUp(.b2))
        #expect(progress.fraction == 1)
    }

    @Test func oneGreatDayIsNotEnough() {
        let results = (0..<8).map { _ in result(.strong, daysAgo: 0) }
        let progress = policy.progress(for: .speaking, at: .b1, results: results, calendar: utc)
        #expect(progress.suggestion == .keepPractising)
        #expect(progress.fraction < 1)
    }

    @Test func progressGrowsWithGoodResults() {
        let few = policy.progress(for: .speaking, at: .b1, results: [result(.effective, daysAgo: 0)], calendar: utc)
        let more = policy.progress(for: .speaking, at: .b1, results: (0..<4).map { result(.effective, daysAgo: Double($0)) }, calendar: utc)
        #expect(few.goodResults == 1 && more.goodResults == 4)
        #expect(more.fraction > few.fraction)
    }

    @Test func onlyTheSameSkillAndLevelCount() {
        let results = (0..<6).map { result(.strong, daysAgo: Double($0), skill: .writing) }
            + (0..<6).map { result(.strong, daysAgo: Double($0), level: .b2) }
        let progress = policy.progress(for: .speaking, at: .b1, results: results, calendar: utc)
        #expect(progress.goodResults == 0)
    }

    @Test func builtInChecksThatCantJudgeGrammarDontCount() {
        #expect(!result(.strong, daysAgo: 0, kind: .writing, source: .builtInRules).countsTowardsLevel)
        #expect(!result(.strong, daysAgo: 0, kind: .lessonFollowUp, source: .builtInRules).countsTowardsLevel)
        #expect(result(.strong, daysAgo: 0, kind: .conversation, source: .builtInRules).countsTowardsLevel)
        #expect(result(.strong, daysAgo: 0, kind: .listeningLesson, source: .builtInRules).countsTowardsLevel)
    }

    @Test func persistentStruggleSuggestsAnEasierLevel() {
        let results = (0..<8).map { result(.needsPractice, daysAgo: Double($0), level: .b2) }
        let progress = policy.progress(for: .speaking, at: .b2, results: results, calendar: utc)
        #expect(progress.suggestion == .considerEasierLevel(.b1))
    }

    @Test func noSuggestionAboveC2() {
        let results = (0..<6).map { result(.strong, daysAgo: Double($0), level: .c2) }
        #expect(policy.progress(for: .speaking, at: .c2, results: results, calendar: utc).suggestion == .keepPractising)
    }
}

@Suite("Levels: roadmap and daily guidance")
struct RoadmapTests {
    @Test func roadmapRunsAllTheWayToC2() {
        let roadmap = LevelRoadmap(current: .b1, target: .c2, dailyMinutes: 30)
        #expect(roadmap.milestones.map(\.level) == [.b2, .c1, .c2])
        // 200 hours at 30 minutes a day = 400 days ≈ 58 weeks per level.
        #expect(roadmap.milestones.map(\.weeksFromNow) == [58, 115, 172])
    }

    @Test func moreDailyTimeMeansSooner() throws {
        let slow = try #require(LevelRoadmap(current: .b1, target: .c2, dailyMinutes: 15).milestones.last).weeksFromNow
        let fast = try #require(LevelRoadmap(current: .b1, target: .c2, dailyMinutes: 45).milestones.last).weeksFromNow
        #expect(fast < slow)
    }

    @Test func progressInTheCurrentLevelShortensTheFirstStep() {
        let fresh = LevelRoadmap(current: .b1, target: .b2, dailyMinutes: 30).milestones[0].weeksFromNow
        let halfway = LevelRoadmap(current: .b1, target: .b2, dailyMinutes: 30, progressInCurrentLevel: 0.5).milestones[0].weeksFromNow
        #expect(halfway < fresh)
    }

    @Test func noMilestonesOnceTheTargetIsReached() {
        #expect(LevelRoadmap(current: .c2, target: .c2, dailyMinutes: 20).milestones.isEmpty)
    }

    @Test func higherLevelsSuggestMoreDailyTime() {
        #expect(LevelRoadmap.suggestedDailyMinutes(for: .b1) < LevelRoadmap.suggestedDailyMinutes(for: .c1))
    }

    @Test func focusGoesToTheLowestThenWeakestSkill() {
        var profile = LearningProfile.default
        profile.skillLevels = [.speaking: .b2, .listening: .b1, .writing: .b2]
        #expect(FocusSkillChooser.focusSkill(profile: profile, results: []) == .listening)

        profile.skillLevels = [.speaking: .b1, .listening: .b1, .writing: .b1]
        let results = [result(.strong, daysAgo: 0, skill: .speaking), result(.strong, daysAgo: 0, skill: .listening),
                       result(.needsPractice, daysAgo: 0, skill: .writing)]
        #expect(FocusSkillChooser.focusSkill(profile: profile, results: results) == .writing)
    }

    @Test func extraTimeGoesToTheFocusSkill() {
        #expect(DailyPlanBuilder.plan(availableMinutes: 20, focus: .speaking) == DailyPlanBuilder.plan(availableMinutes: 20))
        let listening = DailyPlanBuilder.plan(availableMinutes: 20, focus: .listening)
        #expect(listening.first == PlanItem(.conversation, minutes: 5))
        #expect(listening.contains(PlanItem(.listening, minutes: 9)))
        let writing = DailyPlanBuilder.plan(availableMinutes: 20, focus: .writing)
        #expect(writing.contains(PlanItem(.writing, minutes: 4)))
        for focus in LanguageSkill.allCases {
            #expect(DailyPlanBuilder.totalMinutes(DailyPlanBuilder.plan(availableMinutes: 25, focus: focus)) == 25)
            #expect(DailyPlanBuilder.plan(availableMinutes: 10, focus: focus) == DailyPlanBuilder.plan(availableMinutes: 10))
        }
    }

    @Test func levelCheckIsDueEveryFourWeeks() {
        let schedule = LevelCheckSchedule()
        #expect(schedule.isDue(lastCheck: nil, now: start, calendar: utc))
        #expect(!schedule.isDue(lastCheck: start, now: start.addingTimeInterval(27 * day), calendar: utc))
        #expect(schedule.isDue(lastCheck: start, now: start.addingTimeInterval(28 * day), calendar: utc))
    }
}
