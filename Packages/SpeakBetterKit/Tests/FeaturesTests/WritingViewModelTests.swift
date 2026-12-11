import Foundation
import Testing
@testable import Domain
@testable import Features

// MARK: - Fakes

/// Stands in for Apple Intelligence: returns the same draft every time, validated
/// exactly as the real adapter does.
private struct ScriptedWritingCoach: WritingCoach {
    var draft: WritingDraft

    func feedback(on text: String, task: WritingTask, level: CEFRLevel) async throws -> WritingFeedback {
        draft.validated(text: text, task: task)
    }
}

private struct FailingWritingCoach: WritingCoach {
    func feedback(on text: String, task: WritingTask, level: CEFRLevel) async throws -> WritingFeedback {
        throw LanguageModelError.unavailable(.notReady)
    }
}

private struct ScriptedTaskGenerator: WritingTaskGenerator {
    func task(level: CEFRLevel, seed: UInt64) async throws -> WritingTask {
        try WritingTaskDraft(title: "Office plants", prompt: "Write to your team suggesting the office gets some plants, and say why it would help.",
                             genre: "email", focus: "polite suggestions").validated(level: level, seed: seed)
    }
}

private let task = fixture(WritingTaskCatalogue.task(id: "w.b1.weekend"), "w.b1.weekend")

private let firstAttempt = """
Hi Sam,
Last weekend I goed to Brighton with my sister. We discussed about where to eat and in the end we had fish and chips on the beach. \
It was very nice and the weather was good. The sea was quite cold, but my sister still went for a quick swim \
while I watched from the sand. Then we walked along the pier and played some games. After that we took the train home \
because we were tired. How are you? What did you do at the weekend? Write soon.
Best wishes,
Krish
"""

private let draft = WritingDraft(
    task: 3, organisation: 3, grammar: 2, vocabulary: 2,
    corrections: [
        CorrectionDraft(original: "I goed", suggestion: "I went", explanation: "Go is irregular: go, went, gone.", kind: "grammar"),
        CorrectionDraft(original: "discussed about", suggestion: "discussed", explanation: "Discuss takes a direct object.", kind: "grammar"),
        CorrectionDraft(original: "It was very nice", suggestion: "It was lovely", explanation: "More natural in British English.", kind: "naturalness"),
        CorrectionDraft(original: "I flied", suggestion: "I flew", explanation: "Not in the text, so it must be dropped.", kind: "grammar"),
    ],
    upgrades: [UpgradeDraft(original: "tired", upgrade: "worn out", example: "We were completely worn out.")],
    strengths: ["Friendly opening and closing."], nextSteps: ["Check irregular past forms."],
    modelParagraph: "Last weekend I went to Brighton with my sister.")

private func coaching(_ coach: (any WritingCoach)?, status: LanguageModelAvailability = .available,
                      generator: (any WritingTaskGenerator)? = nil) -> CoachingProviders {
    var providers = CoachingProviders.builtIn
    providers.status = FixedLanguageModelStatus(status)
    providers.writing = Preferred(primary: coach, fallback: RuleBasedWritingCoach())
    providers.writingTasks = Preferred(primary: generator, fallback: CatalogueWritingTaskGenerator())
    return providers
}

@MainActor
private func makePractice(coach: (any WritingCoach)? = ScriptedWritingCoach(draft: draft), status: LanguageModelAvailability = .available,
                          store: InMemoryProgressStore = InMemoryProgressStore(),
                          myEnglish: InMemoryMyEnglishRepository = InMemoryMyEnglishRepository()) -> WritingPracticeViewModel {
    WritingPracticeViewModel(task: task, level: .b1,
                             storage: LearnerStorage(profiles: InMemoryLearningRepository(), sessions: InMemoryLearningRepository(),
                                                     progress: ProgressStores(store), myEnglish: myEnglish),
                             coaching: coaching(coach, status: status),
                             context: fixedContext(now: Date(timeIntervalSince1970: 1_800_000_000)))
}

// MARK: - Writing a piece and getting feedback

@MainActor
@Suite("Writing practice: write and get feedback")
struct WritingPracticeViewModelTests {
    @Test func countsWordsAgainstTheTaskLength() {
        let vm = makePractice()
        #expect(vm.wordCountText == "0 words. Aim for 80–120 words.")
        #expect(!vm.canSubmit)
        vm.text = "One two three four five six seven eight nine ten"
        #expect(vm.lengthStatus == .tooShort)
        #expect(vm.canSubmit)
        vm.text = firstAttempt
        #expect(vm.lengthStatus == .withinRange)
        #expect(vm.wordCountText.hasSuffix("Good length."))
    }

    @Test func modelFeedbackShowsCorrectionsBesideTheOriginalAndDropsInventedOnes() async throws {
        let vm = makePractice()
        vm.text = firstAttempt
        vm.submit()
        #expect(vm.phase == .checking)
        await vm.waitForCheck()
        #expect(vm.phase == .feedback)
        let feedback = try #require(vm.feedback)
        #expect(feedback.corrections.map(\.original) == ["I goed", "discussed about", "It was very nice"])
        #expect(feedback.corrections.map(\.suggestion) == ["I went", "discussed", "It was lovely"])
        #expect(feedback.corrections.map(\.isMistake) == [true, true, false])
        #expect(feedback.sourceNote.contains("Apple Intelligence"))
        #expect(feedback.criteria.first { $0.id == "grammar" }?.levelTitle == "Developing")
        // The learner's own text is kept word for word, with the corrected spans marked.
        #expect(feedback.segments.map(\.text).joined() == firstAttempt)
        #expect(feedback.segments.filter { $0.number != nil }.map(\.text) == ["I goed", "discussed about", "It was very nice"])
    }

    @Test func savesTheSubmissionAndAResultForLevelProgress() async throws {
        let store = InMemoryProgressStore()
        let vm = makePractice(store: store)
        vm.text = firstAttempt
        vm.submit()
        await vm.waitForCheck()
        let submissions = try await store.submissions(limit: 10)
        #expect(submissions.count == 1)
        #expect(submissions[0].text == firstAttempt)
        #expect(submissions[0].feedback?.source == .onDeviceModel)
        let results = try await store.results(limit: 10)
        #expect(results.count == 1)
        #expect(results[0].skill == .writing)
        #expect(results[0].kind == .writing)
        #expect(results[0].level == .b1)
        #expect(results[0].countsTowardsLevel)
    }

    @Test func withoutAppleIntelligenceTheBuiltInRulesSayGrammarWasNotChecked() async throws {
        let store = InMemoryProgressStore()
        let vm = makePractice(coach: nil, status: .notEnabled, store: store)
        await vm.load()
        #expect(vm.feedbackNote.contains("Turn on Apple Intelligence"))
        vm.text = firstAttempt
        vm.submit()
        await vm.waitForCheck()
        let feedback = try #require(vm.feedback)
        #expect(feedback.corrections.isEmpty)
        #expect(feedback.noCorrectionsText == "Corrections need Apple Intelligence, so none are shown.")
        #expect(feedback.criteria.first { $0.id == "grammar" }?.levelTitle == "Not checked")
        #expect(feedback.sourceNote.contains("built-in rules"))
        // Kept, but doesn't count towards a level change.
        #expect(try await store.results(limit: 1).first?.countsTowardsLevel == false)
    }

    @Test func fallsBackToTheBuiltInRulesWhenTheModelFails() async {
        let vm = makePractice(coach: FailingWritingCoach())
        vm.text = firstAttempt
        vm.submit()
        await vm.waitForCheck()
        #expect(vm.phase == .feedback)
        #expect(vm.feedback?.sourceNote.contains("built-in rules") == true)
    }

    @Test func cancellingReturnsToTheTextUnchanged() {
        let vm = makePractice()
        vm.text = firstAttempt
        vm.submit()
        vm.cancel()
        #expect(vm.phase == .writing)
        #expect(vm.text == firstAttempt)
    }
}

// MARK: - Saving to My English

@MainActor
@Suite("Writing practice: save mistakes and expressions to My English")
struct WritingSaveTests {
    @Test func savingACorrectionStoresTheOriginalAndTheCorrection() async throws {
        let myEnglish = InMemoryMyEnglishRepository()
        let vm = makePractice(myEnglish: myEnglish)
        vm.text = firstAttempt
        vm.submit()
        await vm.waitForCheck()
        let first = try #require(vm.feedback?.corrections.first)
        await vm.saveCorrection(id: first.id)
        #expect(vm.isSaved(first.id))
        let entries = try await myEnglish.entries()
        #expect(entries.count == 1)
        #expect(entries[0].kind == .mistake)
        #expect(entries[0].expression.original == "I goed")
        #expect(entries[0].expression.alternative == "I went")
        #expect(entries[0].origin == .writing)
        #expect(entries[0].context == task.title)
    }

    @Test func saveAllStoresMistakesAndExpressionsOnce() async throws {
        let myEnglish = InMemoryMyEnglishRepository()
        let vm = makePractice(myEnglish: myEnglish)
        vm.text = firstAttempt
        vm.submit()
        await vm.waitForCheck()
        await vm.saveAll()
        await vm.saveAll()
        let entries = try await myEnglish.entries()
        #expect(entries.count == 4)
        #expect(entries.filter { $0.kind == .mistake }.count == 2)
        #expect(entries.filter { $0.kind == .expression }.count == 2)
    }

    @Test func libraryGroupsSavedEntriesAndDeletes() async throws {
        let myEnglish = InMemoryMyEnglishRepository()
        let vm = makePractice(myEnglish: myEnglish)
        vm.text = firstAttempt
        vm.submit()
        await vm.waitForCheck()
        await vm.saveAll()

        let library = MyEnglishLibraryViewModel(repository: myEnglish)
        #expect(library.isEmpty)
        await library.load()
        #expect(library.sections.map(\.title) == ["Mistakes to fix", "Expressions to use"])
        let card = try #require(library.sections[0].cards.first { $0.original == "I goed" })
        #expect(card.sourceText == "Writing · Grammar · \(task.title)")
        #expect(card.stageTitle == "New")
        await library.delete(id: card.id)
        #expect(library.sections[0].cards.count == 1)
        #expect(try await myEnglish.entries().count == 3)
    }
}

// MARK: - Rewriting from memory

@MainActor
@Suite("Writing practice: rewrite and compare")
struct WritingRewriteTests {
    @Test func rewriteStartsFromTheLearnersOwnTextWithHintsHidden() async {
        let vm = makePractice()
        vm.text = firstAttempt
        vm.submit()
        await vm.waitForCheck()
        #expect(vm.feedback?.rewrite.checklist.first == "Fix the 2 mistakes you were shown, without looking.")
        vm.startRewrite()
        #expect(vm.phase == .rewriting)
        #expect(vm.rewriteText == firstAttempt)
        #expect(vm.hints.isEmpty)
        vm.showsHints = true
        #expect(vm.hints.map(\.suggestion) == ["I went", "discussed", "It was lovely"])
        vm.cancelRewrite()
        #expect(vm.phase == .feedback)
    }

    @Test func checkedRewriteIsComparedAndLinkedButDoesNotCountTowardsALevel() async throws {
        let store = InMemoryProgressStore()
        let vm = makePractice(store: store)
        vm.text = firstAttempt
        vm.submit()
        await vm.waitForCheck()
        vm.startRewrite()
        vm.rewriteText = firstAttempt
            .replacingOccurrences(of: "I goed", with: "I went")
            .replacingOccurrences(of: "We discussed about where to eat", with: "We talked about where to eat")
        #expect(vm.submitTitle == "Check my rewrite")
        vm.submit()
        await vm.waitForCheck()
        #expect(vm.phase == .rewriteFeedback)
        let comparison = try #require(vm.comparison)
        #expect(comparison.rows.map(\.outcomeTitle) == ["Fixed", "Rewritten another way", "Still there"])
        #expect(comparison.summary == "You dealt with 2 of 3 corrections from memory.")

        let submissions = try await store.submissions(limit: 10)
        #expect(submissions.count == 2)
        let rewrite = try #require(submissions.first { $0.rewriteOf != nil })
        #expect(submissions.contains { $0.id == rewrite.rewriteOf })
        #expect(try await store.results(limit: 10).count == 1)
    }
}

// MARK: - Choosing a task

@MainActor
@Suite("Writing practice: choose a task")
struct WritingHomeViewModelTests {
    @Test func offersTasksAtTheWritingLevelAndOneAbove() async {
        var profile = LearningProfile.default
        profile.skillLevels = [.speaking: .b2, .listening: .b2, .writing: .b1]
        let vm = WritingHomeViewModel(storage: testStorage(InMemoryLearningRepository(profile: profile)),
                                      coaching: coaching(nil, status: .unavailable), context: fixedContext(now: .now, seed: 7))
        await vm.load()
        #expect(vm.levelText == "Your writing level: B1 Intermediate. Goal: \(profile.targetLevel.rawValue).")
        #expect(vm.sections.map(\.title) == ["At your level", "Stretch yourself"])
        #expect(vm.sections[0].rows.allSatisfy { $0.task.level == .b1 })
        #expect(vm.sections[1].rows.allSatisfy { $0.task.level == .b2 })
        #expect(vm.sections.flatMap(\.rows).contains { $0.task.register == .professional })
        #expect(!vm.canGenerateTask)
    }

    @Test func atC2ThereIsNoStretchSection() {
        let sections = WritingHomeViewModel.sections(for: .c2)
        #expect(sections.map(\.title) == ["At your level"])
    }

    @Test func generatesATaskWithAppleIntelligence() async throws {
        let vm = WritingHomeViewModel(storage: testStorage(),
                                      coaching: coaching(nil, status: .available, generator: ScriptedTaskGenerator()),
                                      context: fixedContext(now: .now, seed: 42))
        await vm.load()
        #expect(vm.canGenerateTask)
        await vm.generateTask()
        let generated = try #require(vm.generatedRow)
        #expect(generated.title == "Office plants")
        #expect(generated.task.origin == .onDeviceModel)
        #expect(generated.detail.hasPrefix("Email · B1"))
    }

    @Test func showsRecentWritingWithRewritesMarked() async {
        let first = WritingSubmission(date: Date(timeIntervalSince1970: 100), task: task, text: "a b c", feedback: nil)
        let rewrite = WritingSubmission(date: Date(timeIntervalSince1970: 200), task: task, text: "a b c d", feedback: nil, rewriteOf: first.id)
        let vm = WritingHomeViewModel(storage: testStorage(progress: ProgressStores(InMemoryProgressStore(submissions: [first, rewrite]))),
                                      coaching: .builtIn, context: fixedContext(now: .now))
        await vm.load()
        #expect(vm.history.map(\.isRewrite) == [true, false])
        #expect(vm.history.map(\.detail) == ["4 words", "3 words"])
    }

    @Test func factoryBuildsWritingViewModelsFromTheSharedDependencies() {
        let factory = ViewModelFactory(dependencies: .preview())
        let practice = factory.makeWritingPractice(task: task, level: .b2)
        #expect(practice.level == .b2)
        #expect(practice.taskDetail == "Email · Friendly · 80–120 words")
        _ = factory.makeWritingHome()
        _ = factory.makeMyEnglishLibrary()
    }
}

@Suite("Writing feedback: marking corrections in the learner's text")
struct WritingSegmentsTests {
    @Test func overlappingAndMissingSpansAreLeftUnmarked() {
        let corrections = [
            Correction(original: "very nice day", suggestion: "lovely day", explanation: "", kind: .naturalness),
            Correction(original: "nice", suggestion: "pleasant", explanation: "", kind: .vocabulary),
            Correction(original: "absent words", suggestion: "x", explanation: "", kind: .grammar),
        ]
        let segments = WritingFeedbackViewModel.segments(text: "It was a Very nice day.", corrections: corrections)
        #expect(segments.map(\.text) == ["It was a ", "Very nice day", "."])
        #expect(segments.map(\.number) == [nil, 1, nil])
    }
}
