import Foundation
import Testing
@testable import Domain
@testable import Features

// MARK: - Test doubles

/// Stands in for Apple Intelligence: returns fixed model output.
private struct ModelAnswerChecker: AnswerChecker {
    func check(answer: String, context: AnswerContext) async throws -> AnswerFeedback {
        AnswerDraft(
            answersTheQuestion: true, usedFocus: true,
            corrections: [CorrectionDraft(original: "I have went", suggestion: "I've been", explanation: "Use the past participle.", kind: "grammar")],
            upgrades: [UpgradeDraft(original: "nice", upgrade: "delightful", example: "A delightful afternoon.")],
            improvedAnswer: "I've been to Bath this year. It was delightful.", comment: "Good use of the present perfect.", rubric: 3
        ).validated(answer: answer)
    }
}

private struct ModelFollowUps: FollowUpQuestionProvider {
    func questions(for lesson: ExternalLesson, level: CEFRLevel) async throws -> [FollowUpQuestion] {
        try FollowUpDraft.validated([
            FollowUpDraft(prompt: "What have you done this month that you'd never done before?", mode: "spoken"),
            FollowUpDraft(prompt: "Write about a place you have visited more than once.", mode: "written"),
        ], lesson: lesson, level: level)
    }
}

private struct BrokenModel: AnswerChecker, FollowUpQuestionProvider, ChallengeGenerator {
    func check(answer: String, context: AnswerContext) async throws -> AnswerFeedback { throw LanguageModelError.declined }
    func questions(for lesson: ExternalLesson, level: CEFRLevel) async throws -> [FollowUpQuestion] { throw LanguageModelError.declined }
    func challenge(for request: ChallengeRequest) async throws -> Scenario { throw LanguageModelError.declined }
}

private struct ModelChallenges: ChallengeGenerator {
    func challenge(for request: ChallengeRequest) async throws -> Scenario {
        try ChallengeDraft(title: "Office move", task: "Tell your team, and then your director, that the office move has slipped by a month.",
                           tip: "Shift the tone, keep the facts.", keyPhrases: ["slipped", "I'm afraid"]).validated(for: request)
    }
}

private actor FailingLessonStore: LessonProgressRepository, PracticeResultRepository {
    struct Failure: Error, LocalizedError { var errorDescription: String? { "disk full" } }
    func completions() async throws -> [LessonCompletion] { throw Failure() }
    func saveCompletion(_ completion: LessonCompletion) async throws { throw Failure() }
    func saveResult(_ result: PracticeResult) async throws { throw Failure() }
    func results(limit: Int) async throws -> [PracticeResult] { throw Failure() }
}

private let fixedNow = Date(timeIntervalSince1970: 1_797_000_000) // 11 Dec 2026

private func calendar() -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/London") ?? .gmt
    return calendar
}

private func profile(_ levels: [LanguageSkill: CEFRLevel]) -> LearningProfile {
    LearningProfile(skillLevels: levels)
}

private func dependencies(profile: LearningProfile = .default, store: InMemoryProgressStore = InMemoryProgressStore(),
                          coaching: CoachingProviders = .builtIn) -> AppDependencies {
    AppDependencies(
        recorder: FakeAudioRecorder(), playback: FakePlayback(),
        speech: FakeSpeechRecognizer(result: .success("Hello")),
        repository: InMemoryLearningRepository(profile: profile),
        stores: ProgressStores(store), coaching: coaching,
        context: AppContext(now: { fixedNow }, calendar: calendar(), randomSeed: { 1 }))
}

private func withModel(answers: any AnswerChecker = ModelAnswerChecker(), followUps: any FollowUpQuestionProvider = ModelFollowUps(),
                       challenges: any ChallengeGenerator = ModelChallenges()) -> CoachingProviders {
    var coaching = CoachingProviders.builtIn
    coaching.status = FixedLanguageModelStatus(.available)
    coaching.answers = Preferred(primary: answers, fallback: RuleBasedAnswerChecker())
    coaching.followUps = Preferred(primary: followUps, fallback: CatalogueFollowUpProvider())
    coaching.challenges = Preferred(primary: challenges, fallback: OfflineChallengeGenerator())
    return coaching
}

private let presentPerfect = fixture(LessonCatalogue.all.first { $0.title == "Present perfect" }, "Present perfect lesson")
private let listeningB1 = fixture(LessonCatalogue.all.first { $0.skill == .listening && $0.level == .b1 }, "B1 listening lesson")

// MARK: - Lesson list

@MainActor
@Suite("Learn: lessons by level and skill")
struct LearnViewModelTests {
    func make(_ deps: AppDependencies) -> LearnViewModel { ViewModelFactory(dependencies: deps).makeLearn() }

    @Test func b1LearnerSeesTheirLevelThenAStretchLevel() async {
        let vm = make(dependencies(profile: profile([.speaking: .b1, .listening: .b1, .writing: .b2])))
        await vm.load()
        #expect(vm.browsingLevel == .b1)
        #expect(vm.sections.map(\.id) == ["B1", "B2"])
        #expect(vm.sections[0].title == "Your level: B1 Intermediate")
        #expect(vm.sections[1].title.hasPrefix("Stretch"))
        #expect(vm.sections.flatMap(\.rows).allSatisfy { $0.lesson.level == .b1 || $0.lesson.level == .b2 })
    }

    @Test func belowC1TheRoadToC2ShowsAuthenticBritishMaterial() async {
        let vm = make(dependencies())
        await vm.load()
        #expect(!vm.roadToC2Rows.isEmpty)
        #expect(vm.roadToC2Rows.allSatisfy { $0.lesson.level == .c2 })
        #expect(Set(vm.roadToC2Rows.map(\.lesson.source)) == [LessonSources.bbc, LessonSources.guardian])
        #expect(vm.challengeKinds == [.nuance, .idioms, .register, .debate])
    }

    @Test func atC1TheListMovesOnToAuthenticMaterial() async {
        let vm = make(dependencies(profile: profile([.speaking: .c1, .listening: .c1, .writing: .c1])))
        await vm.load()
        #expect(vm.sections.map(\.id) == ["C1", "C2"])
        #expect(vm.sections[1].title == "Authentic British material (C2)")
        #expect(vm.roadToC2Rows.isEmpty) // Already in the list, so not repeated.
    }

    @Test func skillFilterUsesThatSkillsOwnLevel() async {
        let vm = make(dependencies(profile: profile([.speaking: .b1, .listening: .b2, .writing: .b1])))
        await vm.load()
        vm.selectedSkill = .listening
        #expect(vm.browsingLevel == .b2)
        #expect(vm.sections.flatMap(\.rows).allSatisfy { $0.lesson.skill == .listening })
        #expect(vm.sections.first?.id == "B2")
    }

    @Test func levelCanBeChosenByHand() async {
        let vm = make(dependencies())
        await vm.load()
        vm.levelOverride = .c1
        #expect(vm.levelMenuTitle == "Level: C1")
        #expect(vm.sections.map(\.id) == ["C1", "C2"])
        vm.levelOverride = nil
        #expect(vm.levelMenuTitle == "Level: B1 (yours)")
    }

    @Test func doneLessonsAreMarkedWithTheirDate() async {
        let store = InMemoryProgressStore(completions: [LessonCompletion(lessonID: presentPerfect.id, date: fixedNow, rating: .mostlyRight)])
        let vm = make(dependencies(store: store))
        await vm.load()
        let row = vm.sections.flatMap(\.rows).first { $0.id == presentPerfect.id }
        #expect(row?.doneText == "Done 11 Dec")
        #expect(vm.progressText.hasPrefix("1 of "))
    }

    @Test func returningFromALessonPicksUpNewCompletions() async throws {
        let store = InMemoryProgressStore()
        let vm = make(dependencies(store: store))
        await vm.load()
        try await store.saveCompletion(LessonCompletion(lessonID: presentPerfect.id, date: fixedNow, rating: nil))
        await vm.refreshCompletions()
        #expect(vm.sections.flatMap(\.rows).first { $0.id == presentPerfect.id }?.isDone == true)
    }

    @Test func explainsWhenAppleIntelligenceIsOff() async {
        var coaching = CoachingProviders.builtIn
        coaching.status = FixedLanguageModelStatus(.notEnabled)
        let vm = make(dependencies(coaching: coaching))
        await vm.load()
        #expect(vm.modelNotice?.contains("Turn on Apple Intelligence") == true)

        let ready = make(dependencies(coaching: withModel()))
        await ready.load()
        #expect(ready.modelNotice == nil)
    }

    @Test func storageErrorsAreShown() async {
        let deps = AppDependencies(
            recorder: FakeAudioRecorder(), playback: FakePlayback(), speech: FakeSpeechRecognizer(result: .success("")),
            repository: InMemoryLearningRepository(),
            stores: ProgressStores(results: InMemoryProgressStore(), lessons: FailingLessonStore(), writing: InMemoryProgressStore()))
        let vm = make(deps)
        await vm.load()
        #expect(vm.errorMessage?.contains("disk full") == true)
    }

    @Test func everyLessonLinkOpensAtItsRealSource() {
        let hosts = Set(LessonCatalogue.all.compactMap { $0.url.host() })
        #expect(hosts.isSubset(of: ["learnenglish.britishcouncil.org", "www.bbc.co.uk", "www.theguardian.com"]))
        #expect(LessonCatalogue.all.allSatisfy { $0.url.scheme == "https" })
    }
}

// MARK: - Lesson detail

@MainActor
@Suite("Learn: lesson, done marking and follow-up questions")
struct LessonDetailViewModelTests {
    @Test func withoutAModelTheCataloguesOwnQuestionsAreUsed() async {
        let vm = LessonDetailViewModel(lesson: presentPerfect, dependencies: dependencies())
        await vm.load()
        #expect(vm.questions.map(\.prompt) == [presentPerfect.speakingQuestion, presentPerfect.writingQuestion])
        #expect(vm.questionsLabel == "SpeakBetter's own questions")
        #expect(vm.answers.count == 2)
    }

    @Test func withAppleIntelligenceQuestionsAreWrittenForTheLearner() async {
        let vm = LessonDetailViewModel(lesson: presentPerfect, dependencies: dependencies(coaching: withModel()))
        await vm.load()
        #expect(vm.questions.count == 2)
        #expect(vm.questions.allSatisfy { $0.source == .onDeviceModel })
        #expect(vm.questionsLabel?.contains("Apple Intelligence") == true)
        #expect(vm.modelNotice == nil)
    }

    @Test func aFailingModelFallsBackToBuiltInQuestions() async {
        let vm = LessonDetailViewModel(lesson: presentPerfect, dependencies: dependencies(coaching: withModel(followUps: BrokenModel())))
        await vm.load()
        #expect(vm.questions.first?.source == .builtInRules)
        #expect(vm.errorMessage == nil)
    }

    @Test func questionsArePitchedAtTheLearnersLevelForThatSkill() async {
        let vm = LessonDetailViewModel(lesson: presentPerfect, dependencies: dependencies(profile: profile([.writing: .b2])))
        await vm.load()
        #expect(vm.level == .b2) // Grammar counts towards writing.
        #expect(vm.questions.allSatisfy { $0.level == .b2 })
    }

    @Test func markingDoneSavesTheCompletion() async throws {
        let store = InMemoryProgressStore()
        let vm = LessonDetailViewModel(lesson: presentPerfect, dependencies: dependencies(store: store))
        await vm.load()
        #expect(!vm.isDone)
        await vm.markDone(rating: .aboutHalf)
        #expect(vm.doneText == "Done 11 Dec")
        let saved = try await store.completions()
        #expect(saved.map(\.lessonID) == [presentPerfect.id])
        #expect(saved.first?.rating == .aboutHalf)
        // Grammar lessons don't produce a level result: the site's score can't be read.
        #expect(try await store.results(limit: 10).isEmpty)
        await vm.markDone(rating: nil)
        #expect(vm.doneText == "Done 2 times, last 11 Dec")
    }

    @Test func aRatedListeningLessonCountsTowardsListening() async throws {
        let store = InMemoryProgressStore()
        let vm = LessonDetailViewModel(lesson: listeningB1, dependencies: dependencies(store: store))
        await vm.load()
        await vm.markDone(rating: .mostlyRight)
        let results = try await store.results(limit: 10)
        #expect(results.count == 1)
        #expect(results.first?.skill == .listening)
        #expect(results.first?.kind == .listeningLesson)
        #expect(results.first?.rubric == .strong)
        #expect(results.first?.countsTowardsLevel == true)
    }

    @Test func anEasierListeningLessonDoesNotCount() async throws {
        let store = InMemoryProgressStore()
        let vm = LessonDetailViewModel(lesson: listeningB1, dependencies: dependencies(profile: profile([.listening: .b2]), store: store))
        await vm.load()
        await vm.markDone(rating: .mostlyRight)
        #expect(try await store.results(limit: 10).isEmpty)
        #expect(vm.isDone)
    }

    @Test func spokenQuestionsBecomeLanguageCheckedPractice() async throws {
        let vm = LessonDetailViewModel(lesson: presentPerfect, dependencies: dependencies())
        await vm.load()
        let spoken = try #require(vm.questions.first { $0.mode == .spoken })
        let scenario = vm.scenario(for: spoken)
        #expect(scenario.coaching == .languageCheck)
        #expect(scenario.origin == .lessonFollowUp(lessonID: presentPerfect.id))
        // Typing an answer to a spoken question is checked as writing.
        #expect(vm.answer(for: spoken).context.mode == .written)
    }

    @Test func lessonsOpenAtTheSourceWithAttribution() {
        let vm = LessonDetailViewModel(lesson: presentPerfect, dependencies: dependencies())
        #expect(vm.lesson.url.host() == "learnenglish.britishcouncil.org")
        #expect(vm.openTitle == "Open the lesson")
        #expect(vm.attribution.contains("British Council"))
        #expect(!vm.isBrowserPresented)
        vm.isBrowserPresented = true
        #expect(vm.isBrowserPresented)
    }
}

// MARK: - Answers

@MainActor
@Suite("Learn: grammar-checked answers")
struct AnswerViewModelTests {
    func make(_ coaching: CoachingProviders, store: InMemoryProgressStore = InMemoryProgressStore()) -> AnswerViewModel {
        let context = AnswerContext(prompt: "What have you done this year?", focus: "the present perfect",
                                    focusKeywords: ["have"], mode: .written, level: .b1)
        return AnswerViewModel(id: "q", title: "Present perfect", context: context, checker: coaching.answers,
                               results: store, now: { fixedNow })
    }

    @Test func needsAFewWordsBeforeChecking() {
        let vm = make(.builtIn)
        #expect(!vm.canCheck)
        vm.text = "I have went"
        #expect(vm.canCheck)
        #expect(vm.wordCountText == "3 words")
    }

    @Test func modelFeedbackShowsCorrectionsUpgradesAndAPolishedAnswer() async throws {
        let store = InMemoryProgressStore()
        let vm = make(withModel(), store: store)
        vm.text = "I have went to Bath this year. It was nice."
        await vm.check()
        let feedback = try #require(vm.feedback)
        #expect(feedback.rubricTitle == "Effective")
        #expect(feedback.isPositive)
        #expect(feedback.corrections.map(\.suggestion) == ["I've been"])
        #expect(feedback.corrections.first?.original == "I have went")
        #expect(feedback.upgrades.map(\.upgrade) == ["delightful"])
        #expect(feedback.improvedAnswer?.hasPrefix("I've been") == true)
        #expect(feedback.checks == ["Answers the question", "Uses the present perfect"])
        #expect(feedback.sourceText.contains("Apple Intelligence"))
        let results = try await store.results(limit: 5)
        #expect(results.first?.kind == .lessonFollowUp)
        #expect(results.first?.source == .onDeviceModel)
        #expect(results.first?.countsTowardsLevel == true)
    }

    @Test func withoutAModelTheBuiltInCheckSaysItCantJudgeGrammar() async throws {
        let store = InMemoryProgressStore()
        let vm = make(.builtIn, store: store)
        vm.text = "I have been to Bath and Bristol this year with my family."
        await vm.check()
        let feedback = try #require(vm.feedback)
        #expect(feedback.corrections.isEmpty)
        #expect(feedback.noCorrectionsText == nil) // Never claims "no mistakes" without a real check.
        #expect(feedback.sourceText.contains("no grammar corrections"))
        #expect(try await store.results(limit: 5).first?.countsTowardsLevel == false)
    }

    @Test func aFailingModelStillGivesTheBuiltInCheck() async {
        let vm = make(withModel(answers: BrokenModel()))
        vm.text = "I have been to Bath this year."
        await vm.check()
        #expect(vm.feedback?.sourceText.contains("Built-in") == true)
        #expect(vm.errorMessage == nil)
    }

    @Test func savingProblemsDontHideTheFeedback() async {
        let context = AnswerContext(prompt: "Q", focus: "f", focusKeywords: [], mode: .written, level: .b1)
        let vm = AnswerViewModel(id: "q", title: "t", context: context, checker: withModel().answers,
                                 results: FailingLessonStore(), now: { fixedNow })
        vm.text = "I have went to Bath."
        await vm.check()
        #expect(vm.feedback != nil)
        #expect(vm.errorMessage?.contains("disk full") == true)
    }
}

// MARK: - Challenges

@MainActor
@Suite("Learn: C1 to C2 challenges")
struct ChallengeViewModelTests {
    @Test func offlineChallengeIsReadyToAnswer() async throws {
        let vm = ViewModelFactory(dependencies: dependencies()).makeChallenge(kind: .debate)
        await vm.load()
        let challenge = try #require(vm.challenge)
        #expect(challenge.category == .challenge)
        #expect(challenge.level == .c2)
        #expect(vm.levelText == "Pitched at C2 Proficient")
        #expect(vm.sourceText == "From SpeakBetter's own challenges")
        #expect(vm.answer?.context.focus == ChallengeKind.debate.focus)
        #expect(vm.answer?.context.mode == .written)
        #expect(vm.classics.count == ScenarioCatalogue.scenarios(in: .challenge).count)
    }

    @Test func appleIntelligenceWritesFreshChallenges() async {
        let vm = ViewModelFactory(dependencies: dependencies(coaching: withModel())).makeChallenge(kind: .register)
        await vm.load()
        #expect(vm.challenge?.title == "Office move")
        #expect(vm.challenge?.focusKeywords == ["slipped", "I'm afraid"])
        #expect(vm.sourceText == "New challenge from Apple Intelligence")
    }

    @Test func aFailingModelFallsBackToBuiltInChallenges() async {
        let vm = ViewModelFactory(dependencies: dependencies(coaching: withModel(challenges: BrokenModel()))).makeChallenge(kind: .nuance)
        await vm.load()
        #expect(vm.challenge?.origin == .generated(.builtInRules))
        #expect(vm.errorMessage == nil)
    }

    @Test func surpriseMeAndNewChallengeGiveANewTask() async {
        let seeds = SeedCounter()
        var deps = dependencies()
        deps.context.randomSeed = { seeds.next() }
        let vm = ChallengeViewModel(kind: nil, dependencies: deps)
        #expect(vm.title == "C1 to C2 challenges")
        await vm.load()
        let first = vm.challenge?.id
        await vm.generate()
        #expect(vm.challenge?.id != first)
    }
}

/// Hands out 1, 2, 3… so each generated task has a different seed.
private final class SeedCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value: UInt64 = 0
    func next() -> UInt64 {
        lock.lock(); defer { lock.unlock() }
        value += 1
        return value
    }
}
