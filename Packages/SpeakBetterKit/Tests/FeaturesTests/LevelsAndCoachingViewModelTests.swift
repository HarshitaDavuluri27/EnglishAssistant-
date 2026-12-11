import Foundation
import Testing
@testable import Domain
@testable import Features

private let now = Date(timeIntervalSince1970: 1_800_000_000)

@MainActor
@Suite("MVVM: levels, roadmap and daily guidance")
struct LevelsViewModelTests {
    func make(profile: LearningProfile = .default, results: [PracticeResult] = []) -> (LevelsViewModel, InMemoryLearningRepository) {
        let repository = InMemoryLearningRepository(profile: profile)
        let vm = LevelsViewModel(storage: testStorage(repository, progress: ProgressStores(InMemoryProgressStore(results: results))), context: fixedContext(now: now))
        return (vm, repository)
    }

    @Test func newLearnerIsAskedToChooseAndSeesTheRoadToC2() async {
        let (vm, _) = make()
        await vm.load()
        #expect(vm.needsLevelChoice)
        #expect(vm.rows.map(\.levelTitle) == ["B1 Intermediate", "B1 Intermediate", "B1 Intermediate"])
        #expect(vm.milestones.map(\.level) == ["B2 Upper intermediate", "C1 Advanced", "C2 Proficient"])
        #expect(vm.roadmapSummary.contains("C2"))
        #expect(vm.estimateNote.contains("200 hours"))
    }

    @Test func choosingLevelsIsSaved() async throws {
        let (vm, repository) = make()
        await vm.load()
        await vm.setAllLevels(.b1)
        await vm.setLevel(.b2, for: .listening)
        let profile = try await repository.loadProfile()
        #expect(profile.skillLevels == [.speaking: .b1, .listening: .b2, .writing: .b1])
        #expect(!vm.needsLevelChoice)
        #expect(vm.rows.first { $0.skill == .listening }?.level == .b2)
    }

    @Test func suggestsMoreDailyTimeWhenBelowTheLevelTarget() async {
        var profile = LearningProfile.default
        profile.dailyMinutes = 10
        let (vm, _) = make(profile: profile)
        await vm.load()
        #expect(vm.suggestedDailyMinutes == 20)
        #expect(vm.dailyTargetText.contains("20 minutes"))
        await vm.useSuggestedDailyMinutes()
        #expect(vm.dailyMinutes == 20)
        #expect(vm.dailyTargetText.contains("good amount"))
    }

    @Test func moreTimeBringsTheGoalCloser() async {
        let (vm, _) = make()
        await vm.load()
        let before = vm.milestones.last?.whenText
        await vm.setDailyMinutes(45)
        #expect(vm.milestones.last?.whenText != before)
    }

    @Test func offersToMoveUpAfterConsistentGoodResults() async throws {
        var profile = LearningProfile.default
        profile.skillLevels = [.speaking: .b1, .listening: .b1, .writing: .b1]
        let results = (0..<6).map {
            PracticeResult(date: now.addingTimeInterval(Double(-$0) * 86_400), skill: .speaking, level: .b1, kind: .conversation,
                           rubric: .strong, source: .onDeviceModel, title: "x")
        }
        let (vm, repository) = make(profile: profile, results: results)
        await vm.load()
        let speaking = try #require(vm.rows.first { $0.skill == .speaking })
        #expect(speaking.suggestedLevel == .b2)
        #expect(speaking.progress == 1)
        await vm.acceptSuggestion(for: .speaking)
        #expect(try await repository.loadProfile().level(for: .speaking) == .b2)
    }

    @Test func levelCheckIsDueThenDone() async throws {
        var profile = LearningProfile.default
        profile.skillLevels = [.speaking: .b1, .listening: .b1, .writing: .b1]
        let (vm, repository) = make(profile: profile)
        await vm.load()
        #expect(vm.levelCheckDue)
        #expect(vm.levelCheckScenario.category == .challenge)
        await vm.completeLevelCheck()
        #expect(!vm.levelCheckDue)
        #expect(try await repository.loadProfile().lastLevelCheck == now)
    }

    @Test func durationsReadNaturally() {
        #expect(LevelsViewModel.duration(weeks: 1) == "about 1 week")
        #expect(LevelsViewModel.duration(weeks: 6) == "about 6 weeks")
        #expect(LevelsViewModel.duration(weeks: 26) == "about 6 months")
        #expect(LevelsViewModel.duration(weeks: 172) == "about 3.5 years")
    }
}

@MainActor
@Suite("MVVM: Today adapts the plan")
struct TodayAdaptivePlanTests {
    @Test func extraTimeGoesToTheWeakestSkill() async {
        var profile = LearningProfile.default
        profile.dailyMinutes = 20
        profile.skillLevels = [.speaking: .b2, .listening: .b2, .writing: .b1]
        let repository = InMemoryLearningRepository(profile: profile)
        let vm = TodayViewModel(storage: testStorage(repository), context: fixedContext(now: now))
        await vm.load()
        #expect(vm.planRows.map(\.title).contains("Writing"))
        #expect(vm.planSummary == "20 minutes")
    }

    @Test func recommendationSuitsTheLevel() async {
        let repository = InMemoryLearningRepository()
        let vm = TodayViewModel(storage: testStorage(repository), context: fixedContext(now: now))
        await vm.load()
        #expect((vm.recommendedScenario.level ?? .b1) <= .b2)
    }
}

@MainActor
@Suite("MVVM: fresh scenarios")
struct ScenarioGeneratorViewModelTests {
    @Test func makesAScenarioAtTheLearnersSpeakingLevel() async throws {
        var profile = LearningProfile.default
        profile.skillLevels = [.speaking: .c1]
        let vm = ScenarioGeneratorViewModel(
            profiles: InMemoryLearningRepository(profile: profile),
            coaching: coaching(status: FixedLanguageModelStatus(.notEnabled)), context: fixedContext(now: .now, seed: 7))
        await vm.load()
        #expect(vm.levelText == "Pitched at C1 Advanced")
        #expect(vm.engineNote.contains("isn't available"))
        vm.selectedCategory = .britishLife
        await vm.generate()
        let scenario = try #require(vm.scenario)
        #expect(scenario.level == .c1)
        #expect(scenario.category == .britishLife)
        #expect(vm.sourceText?.contains("built-in") == true)
        #expect(vm.buttonTitle == "Another one")
    }

    struct Broken: ScenarioGenerator {
        func scenario(for recipe: ScenarioRecipe) async throws -> Scenario { throw LanguageModelError.failed("x") }
    }

    @Test func reportsAFailureInPlainWords() async {
        let vm = ScenarioGeneratorViewModel(
            profiles: InMemoryLearningRepository(),
            coaching: coaching(status: FixedLanguageModelStatus(.available), scenarios: Preferred(primary: nil, fallback: Broken())),
            context: fixedContext(now: .now))
        await vm.generate()
        #expect(vm.errorMessage?.contains("try again") == true)
        #expect(vm.scenario == nil)
    }
}

@MainActor
@Suite("MVVM: coaching after an answer")
struct SessionCoachingTests {
    func run(_ scenario: Scenario, transcript: String) async throws -> (PracticeSessionViewModel, InMemoryLearningRepository, InMemoryProgressStore) {
        let repository = InMemoryLearningRepository()
        let store = InMemoryProgressStore()
        let deps = AppDependencies(recorder: FakeAudioRecorder(), playback: FakePlayback(),
                                   speech: FakeSpeechRecognizer(result: .success(transcript)), repository: repository,
                                   stores: ProgressStores(store))
        let model = PracticeSessionViewModel(scenario: scenario, dependencies: deps)
        await model.beginRecording()
        await model.endRecording()
        return (model, repository, store)
    }

    @Test func aDeadEndAnswerGetsConversationCoaching() async throws {
        let scenario = try #require(ScenarioCatalogue.scenario(id: "smalltalk.weekend"))
        let (model, repository, store) = try await run(scenario, transcript: "Yes it was fine thanks nothing special really")
        guard case .conversation(let p) = model.coaching.state else {
            Issue.record("Expected conversation coaching, got \(model.coaching.state)")
            return
        }
        #expect(p.questionsText == "No questions back to them")
        #expect(p.moments.contains { $0.title == "No question back" })
        #expect(model.coaching.retryFocus != nil)

        let saved = try #require(try await repository.recentSessions(limit: 1).first)
        #expect(saved.conversationFeedback != nil, "feedback is kept with the session")
        #expect(saved.scenario == scenario)
        let results = try await store.results(limit: 5)
        #expect(results.map(\.kind) == [.conversation])
        #expect(results.first?.skill == .speaking)
    }

    @Test func challengesGetALanguageCheck() async throws {
        let scenario = try #require(ScenarioCatalogue.scenarios(in: .challenge).first)
        let (model, _, store) = try await run(scenario, transcript: "Well it was not exactly ideal to be honest the car broke down and it rained all day long")
        guard case .answer(let p) = model.coaching.state else {
            Issue.record("Expected an answer check, got \(model.coaching.state)")
            return
        }
        #expect(p.focusText?.contains("You used") == true)
        #expect(try await store.results(limit: 5).first?.source == .builtInRules)
    }

    @Test func readingAloudHasNoCoaching() async throws {
        let scenario = try #require(ScenarioCatalogue.scenario(id: "delivery.news"))
        let (model, _, store) = try await run(scenario, transcript: "Good news everyone the new cafe opens on Monday")
        #expect(model.coaching.state == .notNeeded)
        #expect(try await store.results(limit: 5).isEmpty)
    }

    @Test func tryAgainClearsCoachingButKeepsTheFocusUntilThen() async throws {
        let scenario = try #require(ScenarioCatalogue.scenario(id: "smalltalk.weekend"))
        let (model, _, _) = try await run(scenario, transcript: "Yes it was fine")
        #expect(model.coaching.betterReply == nil, "built-in rules don't write a whole reply")
        model.reset()
        #expect(model.coaching.state == .notNeeded)
    }

    @Test func noTranscriptMeansNoCoaching() async throws {
        let repository = InMemoryLearningRepository()
        let deps = AppDependencies(recorder: FakeAudioRecorder(), playback: FakePlayback(),
                                   speech: FakeSpeechRecognizer(result: .failure(.assetsNotInstalled)), repository: repository)
        let model = PracticeSessionViewModel(scenario: ScenarioCatalogue.all[0], dependencies: deps)
        await model.beginRecording()
        await model.endRecording()
        guard case .unavailable(let message) = model.coaching.state else {
            Issue.record("Expected unavailable, got \(model.coaching.state)")
            return
        }
        #expect(message.contains("no transcript"))
    }
}

private func coaching(status: any LanguageModelStatusService,
                      scenarios: Preferred<any ScenarioGenerator> = CoachingProviders.builtIn.scenarios) -> CoachingProviders {
    var coaching = CoachingProviders.builtIn
    coaching.status = status
    coaching.scenarios = scenarios
    return coaching
}
