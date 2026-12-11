import Foundation
import Testing
@testable import Domain
@testable import Features

/// An on-device model stand-in: returns a fixed rewrite, or fails.
private struct ScriptedAnswerChecker: AnswerChecker {
    var improved: String?
    var fails = false

    func check(answer: String, context: AnswerContext) async throws -> AnswerFeedback {
        if fails { throw LanguageModelError.unavailable(.notEnabled) }
        return AnswerFeedback(answersTheQuestion: true, usedFocus: nil,
                              corrections: [Correction(original: "very nice", suggestion: "lovely", explanation: "Sounds warmer.", kind: .vocabulary)],
                              upgrades: [], improvedAnswer: improved, comment: "", rubric: .effective, source: .onDeviceModel)
    }
}

@MainActor
@Suite("Improve and repeat")
struct ShadowingViewModelTests {
    let scenario = ScenarioCatalogue.all[0]
    let firstText = "I went to the seaside on the weekend with my cousin sister. It was very nice."
    let betterText = "I went to the seaside at the weekend with my cousin. It was very nice. How about you? Did you do anything nice?"

    func firstAttempt() -> SessionReport {
        SessionReport(scenarioID: scenario.id, startedAt: Date(), audio: RecordedAudio(fileName: "first.m4a", duration: 10),
                      transcript: Transcript(text: firstText, localeIdentifier: "en-GB", engine: .fake), transcriptionIssue: nil,
                      metrics: SpeechMetrics(duration: 10, wordCount: 15, transcribedFillerCount: 2, longPauseCount: 1))
    }

    func makeModel(retrySays: String? = nil, synthesis: SilentSpeechSynthesizer = SilentSpeechSynthesizer(),
                   store: InMemoryProgressStore = InMemoryProgressStore(),
                   playback: FakePlayback = FakePlayback(),
                   answers: (any AnswerChecker)? = nil) -> ShadowingViewModel {
        var deps = AppDependencies(recorder: FakeAudioRecorder(), playback: playback,
                                   speech: FakeSpeechRecognizer(result: .success(retrySays ?? betterText)),
                                   repository: InMemoryLearningRepository(),
                                   stores: ProgressStores(store))
        deps.audio.synthesis = synthesis
        if let answers {
            var coaching = CoachingProviders.builtIn
            coaching.answers = Preferred(primary: answers, fallback: RuleBasedAnswerChecker())
            deps.coaching = coaching
        }
        return ShadowingViewModel(original: firstAttempt(), scenario: scenario, dependencies: deps)
    }

    @Test func builtInRulesGiveABetterVersionWithoutAppleIntelligence() async {
        let model = makeModel()
        await model.onAppear()
        #expect(model.improvedText == betterText)
        #expect(model.sourceNote?.contains("built-in") == true)
        #expect(model.corrections.map(\.suggestion) == ["cousin", "at the weekend"])
        #expect(model.unchangedNote == nil)
        #expect(!model.isPreparing)
    }

    @Test func onDeviceModelWordingIsPreferred() async {
        let model = makeModel(answers: ScriptedAnswerChecker(improved: "I popped down to the seaside on the weekend with my cousin. It was lovely."))
        await model.onAppear()
        #expect(model.improvedText == "I popped down to the seaside at the weekend with my cousin. It was lovely.")
        #expect(model.sourceNote?.contains("Apple Intelligence") == true)
        #expect(model.corrections.first?.suggestion == "lovely")
    }

    @Test func aFailingModelFallsBackToTheBuiltInRules() async {
        let model = makeModel(answers: ScriptedAnswerChecker(improved: nil, fails: true))
        await model.onAppear()
        #expect(model.improvedText == betterText)
    }

    @Test func listensInTheBritishVoiceAtEitherSpeed() async {
        let synthesis = SilentSpeechSynthesizer()
        let model = makeModel(synthesis: synthesis)
        await model.onAppear()
        await model.listen(rate: .slow)
        await model.listen(rate: .natural)
        let spoken = await synthesis.spoken
        #expect(spoken.map { $0.text } == [betterText, betterText])
        #expect(spoken.map { $0.rate } == [.slow, .natural])
        #expect(!model.isSpeaking)
        #expect(model.voiceNote == nil)
    }

    @Test func missingBritishVoiceIsExplained() async {
        let model = makeModel(synthesis: SilentSpeechSynthesizer(voiceAvailable: false))
        await model.onAppear()
        #expect(model.voiceNote?.contains("Spoken Content") == true)
    }

    @Test func savesCorrectionsToMyEnglishOnce() async throws {
        let store = InMemoryProgressStore()
        let model = makeModel(store: store)
        await model.onAppear()
        #expect(model.showsSaveAll)
        let id = try #require(model.corrections.first?.id)
        await model.save(correctionID: id)
        await model.save(correctionID: id)
        #expect(try await store.expressions().count == 1)
        #expect(model.corrections.first?.isSaved == true)

        await model.saveAll()
        let saved = try await store.expressions()
        #expect(Set(saved.map(\.alternative)) == ["cousin", "at the weekend"])
        #expect(model.corrections.allSatisfy { $0.isSaved })
        #expect(!model.showsSaveAll)
    }

    @Test func retryIsComparedSideBySide() async throws {
        let model = makeModel()
        await model.onAppear()
        #expect(model.comparison == nil)

        await model.retry.beginRecording()
        await model.retry.endRecording()
        let comparison = try #require(model.comparison)
        #expect(comparison.firstText == firstText)
        #expect(comparison.retryText == betterText)
        let wording = try #require(comparison.rows.first)
        #expect(wording.title == "Matches the better version")
        #expect(wording.after == "100%")
        #expect(wording.isImprovement)
        #expect(comparison.rows.contains { $0.title == "Fillers heard" && $0.isImprovement })
        #expect(comparison.missedWordsText == nil)
    }

    @Test func retryRecordsGuidedRepetitionOfSavedPhrases() async throws {
        let store = InMemoryProgressStore()
        let model = makeModel(store: store)
        await model.onAppear()
        await model.saveAll()

        await model.retry.beginRecording()
        await model.retry.endRecording()
        await model.processRetry()
        await model.processRetry() // Runs once per retry.

        #expect(model.retryFeedback != nil)
        let saved = try await store.expressions()
        #expect(saved.allSatisfy { $0.uses.count == 1 })
        #expect(saved.allSatisfy { $0.uses.first?.mode == .guidedRepetition && $0.uses.first?.wasCorrect == true })
        #expect(saved.allSatisfy { $0.stage == .guidedRepetition })
    }

    @Test func missedWordsAreListedAndRecordAgainResets() async throws {
        let model = makeModel(retrySays: "I went to the seaside at the weekend with my cousin.")
        await model.onAppear()
        await model.retry.beginRecording()
        await model.retry.endRecording()
        let comparison = try #require(model.comparison)
        #expect(comparison.missedWordsText?.hasPrefix("Listen for:") == true)
        #expect(comparison.rows.first?.after != "100%")

        model.recordAgain()
        #expect(model.comparison == nil)
        #expect(model.retryReportID == nil)
    }

    @Test func playsBothAttempts() async throws {
        let playback = FakePlayback()
        let model = makeModel(playback: playback)
        await model.onAppear()
        await model.retry.beginRecording()
        await model.retry.endRecording()
        await model.playFirstAttempt()
        await model.playRetry()
        let played = await playback.played
        #expect(played.first?.fileName == "first.m4a")
        #expect(played.count == 2)
    }

    @Test func improveIsOfferedOnlyWithATranscript() async {
        let ok = PracticeSessionViewModel(scenario: scenario, dependencies: .preview())
        #expect(!ok.canImproveAndRepeat)
        await ok.beginRecording()
        await ok.endRecording()
        #expect(ok.canImproveAndRepeat)

        let deps = AppDependencies(recorder: FakeAudioRecorder(), playback: FakePlayback(),
                                   speech: FakeSpeechRecognizer(result: .failure(.noSpeechDetected)),
                                   repository: InMemoryLearningRepository())
        let none = PracticeSessionViewModel(scenario: scenario, dependencies: deps)
        await none.beginRecording()
        await none.endRecording()
        #expect(none.shadowingReport != nil)
        #expect(!none.canImproveAndRepeat)
    }

    @Test func comparisonSummaryCountsImprovements() {
        let rows = [ComparisonRow(title: "A", before: "1", after: "2", change: .better),
                    ComparisonRow(title: "B", before: "1", after: "0", change: .worse)]
        let vm = AttemptComparisonViewModel(firstText: "a", retryText: "b", retryTranscriptionMessage: nil, rows: rows, missedWords: [])
        #expect(vm.summary.hasPrefix("One thing improved"))
        #expect(vm.rows.map(\.changeTitle) == ["Better", "Not yet"])
        #expect(Set(vm.rows.map(\.changeSymbol)).count == 2)
    }
}

@MainActor
@Suite("My English library")
struct MyEnglishLibraryViewModelTests {
    @Test func showsOwnExpressionsThenExamples() async throws {
        let store = InMemoryProgressStore()
        let model = MyEnglishLibraryViewModel(repository: store, synthesis: SilentSpeechSynthesizer())
        await model.load()
        #expect(!model.hasOwnExpressions)
        #expect(model.examplesSectionTitle == "Examples")
        #expect(model.examples.cards.count == NaturalEnglishExamples.all.count)

        try await store.saveExpression(SavedExpression(original: "on the weekend", alternative: "at the weekend", explanation: "British usage."))
        await model.load()
        #expect(model.ownCards.map(\.alternative) == ["at the weekend"])
        #expect(model.ownCards.first?.stageTitle == "New")
        #expect(model.examplesSectionTitle == "More examples")
    }

    @Test func listensAndDeletes() async throws {
        let store = InMemoryProgressStore()
        let synthesis = SilentSpeechSynthesizer()
        let expression = SavedExpression(original: "I have a doubt", alternative: "I've got a question", explanation: "x")
        try await store.saveExpression(expression)
        let model = MyEnglishLibraryViewModel(repository: store, synthesis: synthesis)
        await model.load()

        await model.listen(to: expression.id)
        #expect(await synthesis.spoken.map { $0.text } == ["I've got a question"])
        #expect(model.speakingCardID == nil)

        await model.delete(id: expression.id)
        #expect(model.ownCards.isEmpty)
        #expect(try await store.expressions().isEmpty)
    }
}
