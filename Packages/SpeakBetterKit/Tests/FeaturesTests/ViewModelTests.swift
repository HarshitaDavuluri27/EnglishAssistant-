import Foundation
import Testing
@testable import Domain
@testable import Features

private func session(daysAgo: Double, scenario: String = "smalltalk.weekend", wpm: Double? = nil, transcript: Bool = false) -> PracticeSession {
    PracticeSession(
        scenarioID: scenario, startedAt: Date().addingTimeInterval(-daysAgo * 86_400),
        audio: RecordedAudio(fileName: "\(UUID()).m4a", duration: 65),
        transcript: transcript ? Transcript(text: "Hi", localeIdentifier: "en-GB", engine: .fake) : nil,
        transcriptionIssue: nil,
        metrics: SpeechMetrics(duration: 65, wordsPerMinute: wpm)
    )
}

@MainActor
@Suite("MVVM: Today view model")
struct TodayViewModelTests {
    func make(_ repository: some ProfileRepository & PracticeSessionRepository) -> TodayViewModel {
        TodayViewModel(profiles: repository, sessions: repository, now: { Date() }, calendar: .current)
    }

    @Test func showsTheStandardPlanBeforeLoading() {
        let vm = make(InMemoryLearningRepository())
        #expect(vm.planSummary == "16 minutes")
        #expect(vm.planRows.map(\.title) == ["Conversation", "Grammar", "Listening", "Expression revision"])
        #expect(vm.planRows.first?.minutesText == "5 min")
    }

    @Test func badgeCountsTodaysPractice() async {
        let vm = make(InMemoryLearningRepository(sessions: [session(daysAgo: 0), session(daysAgo: 0, scenario: "smalltalk.weather"), session(daysAgo: 2)]))
        #expect(!vm.badge.isPositive)
        await vm.load()
        #expect(vm.badge == .init(text: "2 practised today", symbolName: "checkmark.circle", isPositive: true))
    }

    @Test func recommendsSomethingNotPractisedRecently() async {
        let vm = make(InMemoryLearningRepository(sessions: [session(daysAgo: 0, scenario: "smalltalk.weekend")]))
        await vm.load()
        #expect(vm.recommendedScenario.id != "smalltalk.weekend")
    }

    @Test func dailyTimeChangesThePlanAndIsSaved() async throws {
        let repository = InMemoryLearningRepository()
        let vm = make(repository)
        await vm.setDailyMinutes(10)
        #expect(vm.planSummary == "10 minutes")
        #expect(vm.planRows.map(\.title) == ["Conversation", "One correction", "Recall exercise"])
        #expect(try await repository.loadProfile().dailyMinutes == 10)
    }

    @Test func storageErrorsAreShown() async {
        let vm = make(FailingRepository())
        await vm.load()
        #expect(vm.errorMessage?.contains("disk full") == true)
    }

    @Test func storageWarningComesFromTheFactory() {
        var deps = AppDependencies.preview()
        deps.storageWarning = "Can't save"
        #expect(ViewModelFactory(dependencies: deps).makeToday().storageWarning == "Can't save")
    }
}

@MainActor
@Suite("MVVM: Progress view model")
struct ProgressViewModelTests {
    @Test func rowsAreReadyToDisplayNewestFirst() async {
        let old = session(daysAgo: 3, wpm: 128, transcript: true), new = session(daysAgo: 0)
        let vm = ProgressViewModel(sessions: InMemoryLearningRepository(sessions: [old, new]))
        await vm.load()
        #expect(vm.rows.map(\.id) == [new.id, old.id])
        #expect(vm.rows[1].title == "Your weekend")
        #expect(vm.rows[1].durationText == "1:05")
        #expect(vm.rows[1].paceText == "128 wpm")
        #expect(vm.rows[1].hasTranscript)
        #expect(vm.rows[0].paceText == nil)
        #expect(!vm.isEmpty)
    }

    @Test func unknownScenarioGetsAGenericTitle() async {
        let vm = ProgressViewModel(sessions: InMemoryLearningRepository(sessions: [session(daysAgo: 0, scenario: "retired.id")]))
        await vm.load()
        #expect(vm.rows.first?.title == "Practice")
    }

    @Test func swipeToDeleteRemovesFromStorage() async throws {
        let a = session(daysAgo: 0), b = session(daysAgo: 1)
        let repository = InMemoryLearningRepository(sessions: [a, b])
        let vm = ProgressViewModel(sessions: repository)
        await vm.load()
        await vm.delete(at: IndexSet(integer: 0))
        #expect(vm.rows.map(\.id) == [b.id])
        #expect(try await repository.recentSessions(limit: 5).map(\.id) == [b.id])
    }

    @Test func emptyAndErrorStates() async {
        let empty = ProgressViewModel(sessions: InMemoryLearningRepository())
        await empty.load()
        #expect(empty.isEmpty && empty.errorMessage == nil)
        let failing = ProgressViewModel(sessions: FailingRepository())
        await failing.load()
        #expect(failing.errorMessage?.contains("disk full") == true)
        await failing.delete(id: UUID())
        #expect(failing.errorMessage?.contains("couldn't be deleted") == true)
    }
}

@Suite("MVVM: catalogue view models")
struct CatalogueViewModelTests {
    @Test func practiceGroupsEveryScenarioByCategory() {
        let vm = PracticeViewModel()
        #expect(vm.sections.map(\.category) == ScenarioCategory.allCases)
        #expect(vm.sections.flatMap(\.scenarios).count == ScenarioCatalogue.all.count)
    }

    @Test func practiceSkipsEmptyCategories() {
        let vm = PracticeViewModel(scenarios: ScenarioCatalogue.scenarios(in: .workplace))
        #expect(vm.sections.map(\.category) == [.workplace])
    }

    @Test func learnLinksToTheBritishCouncilAndMarksComingSoon() {
        let vm = LearnViewModel()
        #expect(vm.lessonsURL.host() == "learnenglish.britishcouncil.org")
        #expect(vm.areas.map(\.title) == ["Grammar", "Listening", "Vocabulary", "Quizzes"])
        #expect(vm.areas.allSatisfy { !$0.isAvailable })
    }

    @Test func myEnglishShowsExamplesWithTheirStage() {
        let vm = MyEnglishViewModel()
        #expect(vm.cards.count == NaturalEnglishExamples.all.count)
        #expect(vm.cards.allSatisfy { $0.stageTitle == "New" })

        let used = SavedExpression(original: "a", alternative: "b", explanation: "c",
                                   uses: [ExpressionUse(sessionID: UUID(), date: Date(), mode: .recall, wasCorrect: true)])
        #expect(MyEnglishViewModel(expressions: [used]).cards.first?.stageTitle == "Recalling")
    }
}

@Suite("MVVM: session report view model")
struct SessionReportViewModelTests {
    let audio = RecordedAudio(fileName: "a", duration: 65)

    @Test func formatsMeasurements() {
        let report = SessionReport(scenarioID: "s", startedAt: Date(), audio: audio,
                                   transcript: Transcript(text: "Hello there", localeIdentifier: "en-GB", engine: .fake),
                                   transcriptionIssue: nil,
                                   metrics: SpeechMetrics(duration: 65, wordCount: 140, wordsPerMinute: 129, transcribedFillerCount: 3, longPauseCount: 2, flags: [.fillersMayBeUndercounted]))
        let vm = SessionReportViewModel(report: report)
        #expect(vm.transcriptText == "Hello there")
        #expect(vm.transcriptionMessage == nil)
        #expect(vm.rows.map(\.value) == ["1:05", "140", "129 words a minute", "3", "2"])
        #expect(vm.warnings.map(\.message) == ["Some fillers may not be transcribed"])
    }

    @Test func unmeasuredValuesSaySo() {
        let report = SessionReport(scenarioID: "s", startedAt: Date(), audio: audio, transcript: nil,
                                   transcriptionIssue: .assetsNotInstalled, metrics: SpeechMetrics(duration: 65, flags: [.noTranscript]))
        let vm = SessionReportViewModel(report: report, saveError: "nope")
        #expect(vm.transcriptText == nil)
        #expect(vm.transcriptionMessage == TranscriptionIssue.assetsNotInstalled.message)
        #expect(vm.rows.dropFirst().allSatisfy { $0.value == SessionReportViewModel.notMeasured })
        #expect(vm.saveError == "nope")
    }
}

@MainActor
@Suite("MVVM: practice session presentation")
struct PracticeSessionPresentationTests {
    func make(speech: FakeSpeechRecognizer = FakeSpeechRecognizer(result: .success("I spent the weekend walking in the hills")),
              recorder: FakeAudioRecorder = FakeAudioRecorder(),
              repository: InMemoryLearningRepository = InMemoryLearningRepository()) -> PracticeSessionViewModel {
        ViewModelFactory(dependencies: AppDependencies(recorder: recorder, playback: FakePlayback(), speech: speech, repository: repository))
            .makePracticeSession(for: ScenarioCatalogue.all[0])
    }

    @Test func idleState() {
        let vm = make()
        #expect(!vm.showsCancel && !vm.showsActivityIndicator && !vm.showsRetry && !vm.showsPermissionHelp)
        #expect(!vm.isRecordButtonBusy)
        #expect(vm.report == nil)
        #expect(vm.suggestedLengthText == "Aim for about 60 seconds.")
    }

    @Test func recordingState() async {
        let vm = make()
        await vm.beginRecording()
        #expect(vm.isRecording && vm.showsCancel && !vm.isRecordButtonBusy)
        #expect(vm.elapsedText.hasPrefix("0:0"))
    }

    @Test func reportState() async {
        let vm = make()
        await vm.beginRecording()
        await vm.endRecording()
        #expect(vm.report?.transcriptText == "I spent the weekend walking in the hills")
        #expect(!vm.showsCancel)
    }

    @Test func deniedState() async {
        let vm = make(recorder: FakeAudioRecorder(permission: .denied))
        await vm.beginRecording()
        #expect(vm.showsPermissionHelp && !vm.showsRetry)
    }

    @Test func failedState() async {
        let vm = make(recorder: FakeAudioRecorder(prepareError: .microphoneUnavailable))
        await vm.beginRecording()
        #expect(vm.showsRetry && !vm.showsPermissionHelp)
    }

    @Test(arguments: [
        (SpeechAvailability.needsDownload, SpeechBanner.Action.prepare),
        (.permissionRequired, .prepare),
        (.permissionDenied, .openSettings),
    ])
    func bannerOffersTheRightAction(availability: SpeechAvailability, action: SpeechBanner.Action) async {
        let vm = make(speech: FakeSpeechRecognizer(result: .success("x"), availability: availability))
        await vm.refreshSpeechAvailability()
        #expect(vm.speechBanner?.action == action)
        #expect(vm.speechBanner?.actionTitle != nil)
    }

    @Test func noBannerWhenReadyAndNoButtonWhenNothingCanBeDone() async {
        let ready = make()
        await ready.refreshSpeechAvailability()
        #expect(ready.speechBanner == nil)
        let unavailable = make(speech: FakeSpeechRecognizer(result: .success("x"), availability: .unavailable))
        await unavailable.refreshSpeechAvailability()
        #expect(unavailable.speechBanner?.action == nil)
        #expect(unavailable.speechBanner?.message.isEmpty == false)
    }

    @Test func usesTheLearnersSpeechLocale() async {
        var profile = LearningProfile.default
        profile.speechLocaleIdentifier = "en-IE"
        let vm = make(repository: InMemoryLearningRepository(profile: profile))
        await vm.onAppear()
        #expect(vm.locale.identifier == "en-IE")
    }

    @Test func leavingWhileRecordingCancels() async {
        let recorder = FakeAudioRecorder()
        let vm = make(recorder: recorder)
        await vm.beginRecording()
        await vm.onDisappear()
        #expect(vm.phase == .idle)
        #expect(await recorder.cancelCount == 1)
    }
}
