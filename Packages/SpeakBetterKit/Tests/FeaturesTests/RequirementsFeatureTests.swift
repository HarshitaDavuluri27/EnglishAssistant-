import Foundation
import Testing
@testable import Domain
@testable import Features

/// A repository that always fails, to check the app degrades gracefully.
actor FailingRepository: LearningRepository {
    struct Failure: Error, LocalizedError { var errorDescription: String? { "disk full" } }
    func loadProfile() async throws -> LearningProfile { throw Failure() }
    func saveProfile(_ profile: LearningProfile) async throws { throw Failure() }
    func save(_ session: PracticeSession) async throws { throw Failure() }
    func recentSessions(limit: Int) async throws -> [PracticeSession] { throw Failure() }
    func deleteSession(id: UUID) async throws { throw Failure() }
}

@MainActor
func waitUntil(_ condition: @MainActor () async -> Bool) async throws {
    for _ in 0..<300 {
        if await condition() { return }
        try await Task.sleep(for: .milliseconds(10))
    }
}

@Suite("Plan: five tabs")
struct TabRequirementTests {
    @Test func tabsMatchThePlanInOrder() {
        #expect(AppTab.allCases.map(\.title) == ["Today", "Practice", "Learn", "My English", "Progress"])
    }

    @Test func everyTabHasAnIcon() {
        #expect(AppTab.allCases.allSatisfy { !$0.symbolName.isEmpty })
        #expect(Set(AppTab.allCases.map(\.symbolName)).count == AppTab.allCases.count)
    }
}

@MainActor
@Suite("Plan: push-to-talk pipeline requirements")
struct PipelineRequirementTests {
    let scenario = ScenarioCatalogue.all[0]

    func deps(
        recorder: FakeAudioRecorder = FakeAudioRecorder(),
        speech: FakeSpeechRecognizer = FakeSpeechRecognizer(result: .success("I had a lovely weekend by the sea, thanks for asking")),
        repository: any LearningRepository = InMemoryLearningRepository()
    ) -> AppDependencies {
        AppDependencies(recorder: recorder, playback: FakePlayback(), speech: speech, repository: repository)
    }

    @Test func speechIsRecognisedInBritishEnglish() async {
        let speech = FakeSpeechRecognizer(result: .success("Hello there everyone, lovely to meet you"))
        let model = RecordingModel(scenario: scenario, dependencies: deps(speech: speech))
        await model.beginRecording()
        await model.endRecording()
        #expect(await speech.lastLocale?.identifier == "en-GB")
    }

    @Test func refusedMicrophoneNeverStartsRecording() async {
        let recorder = FakeAudioRecorder(permission: .denied)
        let model = RecordingModel(scenario: scenario, dependencies: deps(recorder: recorder))
        await model.beginRecording()
        #expect(model.phase == .permissionDenied)
        #expect(await recorder.startCount == 0)
    }

    @Test func canTryAgainAfterAFailure() async {
        let recorder = FakeAudioRecorder(recordedDuration: 0.1)
        let model = RecordingModel(scenario: scenario, dependencies: deps(recorder: recorder))
        await model.beginRecording()
        await model.endRecording()
        #expect(model.phase == .failed(.tooShort))
        await recorder.setRecordedDuration(8)
        await model.beginRecording()
        await model.endRecording()
        if case .report = model.phase {} else { Issue.record("Expected a report, got \(model.phase)") }
    }

    @Test(arguments: [
        TranscriptionIssue.unsupportedLocale, .assetsNotInstalled, .permissionDenied, .permissionNeeded, .engineUnavailable, .failed("boom"),
    ])
    func everyTranscriptionProblemStillGivesAnHonestReport(issue: TranscriptionIssue) async {
        let model = RecordingModel(scenario: scenario, dependencies: deps(speech: FakeSpeechRecognizer(result: .failure(issue))))
        await model.beginRecording()
        await model.endRecording()
        guard case .report(let report) = model.phase else {
            Issue.record("Expected a report, got \(model.phase)")
            return
        }
        #expect(report.transcriptionIssue == issue)
        #expect(report.metrics.wordCount == nil)
        #expect(report.metrics.wordsPerMinute == nil)
        #expect(report.metrics.transcribedFillerCount == nil)
        #expect(report.metrics.duration > 0, "Duration is real even without a transcript")
    }

    @Test func emptyTranscriptIsReportedAsNoSpeech() async {
        let model = RecordingModel(scenario: scenario, dependencies: deps(speech: FakeSpeechRecognizer(result: .success("   "))))
        await model.beginRecording()
        await model.endRecording()
        guard case .report(let report) = model.phase else {
            Issue.record("Expected a report, got \(model.phase)")
            return
        }
        #expect(report.transcriptionIssue == .noSpeechDetected)
    }

    @Test func quietInputIsFlagged() async throws {
        let recorder = FakeAudioRecorder(level: -75)
        let model = RecordingModel(scenario: scenario, dependencies: deps(recorder: recorder))
        await model.beginRecording()
        try await Task.sleep(for: .milliseconds(250))
        await model.endRecording()
        guard case .report(let report) = model.phase else {
            Issue.record("Expected a report, got \(model.phase)")
            return
        }
        #expect(!report.audio.levelSamples.isEmpty, "Levels are sampled while recording")
        #expect(report.metrics.flags.contains(.possibleSilence))
    }

    @Test func meterShowsInputWhileRecording() async throws {
        let recorder = FakeAudioRecorder(level: -12)
        let model = RecordingModel(scenario: scenario, dependencies: deps(recorder: recorder))
        await model.beginRecording()
        try await waitUntil { model.inputLevel > 0 }
        #expect(model.inputLevel == RecordingModel.normalised(-12))
        await model.endRecording()
        #expect(model.inputLevel == 0)
    }

    @Test func audioServicesResetLosesTheTakeSafely() async throws {
        let recorder = FakeAudioRecorder()
        let model = RecordingModel(scenario: scenario, dependencies: deps(recorder: recorder))
        await model.beginRecording()
        try await waitUntil { await recorder.hasEventListeners }
        await recorder.send(.mediaServicesReset)
        try await waitUntil { model.phase == .failed(.audioServicesReset) }
        #expect(model.phase == .failed(.audioServicesReset))
        #expect(await recorder.cancelCount == 1)
    }

    @Test func lostHeadsetStopsAndKeepsTheTake() async throws {
        let recorder = FakeAudioRecorder()
        let model = RecordingModel(scenario: scenario, dependencies: deps(recorder: recorder))
        await model.beginRecording()
        try await waitUntil { await recorder.hasEventListeners }
        await recorder.send(.inputRouteLost)
        try await waitUntil { if case .report = model.phase { true } else { false } }
        guard case .report(let report) = model.phase else {
            Issue.record("Expected a report, got \(model.phase)")
            return
        }
        #expect(report.audio.wasInterrupted)
    }

    @Test func eventsWhenNotRecordingAreIgnored() async throws {
        let recorder = FakeAudioRecorder()
        let model = RecordingModel(scenario: scenario, dependencies: deps(recorder: recorder))
        await model.beginRecording()
        try await waitUntil { await recorder.hasEventListeners }
        await recorder.send(.interruptionEnded)
        try await Task.sleep(for: .milliseconds(50))
        #expect(model.phase.isRecording)
    }

    @Test func cancelledRecordingIsNotSaved() async throws {
        let repository = InMemoryLearningRepository()
        let model = RecordingModel(scenario: scenario, dependencies: deps(repository: repository))
        await model.beginRecording()
        await model.cancel()
        await model.endRecording()
        #expect(model.phase == .idle)
        #expect(try await repository.recentSessions(limit: 5).isEmpty)
    }

    @Test func saveFailureStillShowsTheReportAndKeepsAudioForReplay() async {
        let recorder = FakeAudioRecorder()
        let model = RecordingModel(scenario: scenario, dependencies: deps(recorder: recorder, repository: FailingRepository()))
        await model.beginRecording()
        await model.endRecording()
        if case .report = model.phase {} else { Issue.record("Expected a report, got \(model.phase)") }
        #expect(model.saveError?.contains("disk full") == true)
        #expect(await recorder.discarded.isEmpty, "Audio kept so the learner can still replay it")

        // Moving on deletes the unsaved file.
        model.reset()
        try? await waitUntil { await !recorder.discarded.isEmpty }
        #expect(await recorder.discarded.count == 1)
    }

    @Test func replayPlaysTheLearnersOwnRecording() async {
        let playback = FakePlayback()
        let model = RecordingModel(scenario: scenario, dependencies: AppDependencies(
            recorder: FakeAudioRecorder(), playback: playback,
            speech: FakeSpeechRecognizer(result: .success("I went for a long walk along the river")),
            repository: InMemoryLearningRepository()))
        await model.playRecording()
        #expect(await playback.played.isEmpty, "Nothing to play before a report")
        await model.beginRecording()
        await model.endRecording()
        await model.playRecording()
        guard case .report(let report) = model.phase else { return }
        #expect(await playback.played == [report.audio])
    }

    @Test func sessionIsSavedWithItsScenario() async throws {
        let repository = InMemoryLearningRepository()
        let model = RecordingModel(scenario: scenario, dependencies: deps(repository: repository))
        await model.beginRecording()
        await model.endRecording()
        let saved = try await repository.recentSessions(limit: 1)
        #expect(saved.first?.scenarioID == scenario.id)
        #expect(saved.first?.transcript?.text.isEmpty == false)
    }

    @Test func speechPermissionFlow() async {
        let speech = FakeSpeechRecognizer(result: .success("x"), availability: .permissionRequired, availabilityAfterSetup: .ready(.onDeviceRecognizer))
        let model = RecordingModel(scenario: scenario, dependencies: deps(speech: speech))
        await model.refreshSpeechAvailability()
        #expect(model.speechAvailability?.canTranscribe == false)
        await model.prepareSpeech()
        #expect(model.speechAvailability?.canTranscribe == true)
        #expect(!model.isPreparingSpeech)
    }
}

@MainActor
@Suite("Plan: Today and Progress")
struct AppModelRequirementTests {
    func session(daysAgo: Double, scenario: String = "smalltalk.weekend") -> PracticeSession {
        PracticeSession(scenarioID: scenario, startedAt: Date().addingTimeInterval(-daysAgo * 86_400),
                        audio: RecordedAudio(fileName: "\(UUID()).m4a", duration: 10),
                        transcript: nil, transcriptionIssue: nil, metrics: SpeechMetrics(duration: 10))
    }

    @Test func todayPlanFollowsTheLearnersTime() async throws {
        let repository = InMemoryLearningRepository()
        let model = AppModel(dependencies: AppDependencies(recorder: FakeAudioRecorder(), playback: FakePlayback(),
                                                           speech: FakeSpeechRecognizer(result: .success("x")), repository: repository))
        await model.refresh()
        #expect(DailyPlanBuilder.totalMinutes(model.todayPlan) == 16)
        await model.updateDailyMinutes(10)
        #expect(DailyPlanBuilder.totalMinutes(model.todayPlan) == 10)
        #expect(try await repository.loadProfile().dailyMinutes == 10, "The choice is saved")
    }

    @Test func progressIsNewestFirstAndCountsOnlyToday() async {
        let old = session(daysAgo: 3), new = session(daysAgo: 0)
        let repository = InMemoryLearningRepository(sessions: [old, new])
        let model = AppModel(dependencies: AppDependencies(recorder: FakeAudioRecorder(), playback: FakePlayback(),
                                                           speech: FakeSpeechRecognizer(result: .success("x")), repository: repository))
        await model.refresh()
        #expect(model.recentSessions.map(\.id) == [new.id, old.id])
        #expect(model.sessionsToday == 1)
    }

    @Test func storageProblemsAreExplainedNotHidden() async {
        let model = AppModel(dependencies: AppDependencies(recorder: FakeAudioRecorder(), playback: FakePlayback(),
                                                           speech: FakeSpeechRecognizer(result: .success("x")), repository: FailingRepository()))
        await model.refresh()
        #expect(model.loadError?.contains("disk full") == true)
        #expect(model.recentSessions.isEmpty)
    }

    @Test func storageWarningIsCarriedToTheApp() {
        let deps = AppDependencies(recorder: FakeAudioRecorder(), playback: FakePlayback(),
                                   speech: FakeSpeechRecognizer(result: .success("x")), repository: InMemoryLearningRepository(),
                                   storageWarning: "Can't save")
        #expect(AppModel(dependencies: deps).dependencies.storageWarning == "Can't save")
    }
}

@Suite("Plan: plain-English messages for every state")
struct CopyRequirementTests {
    static let phases: [RecordingPhase] = StateMachineSamples.phases

    @Test func everyPhaseHasStatusText() {
        for phase in Self.phases { #expect(!phase.statusText.isEmpty) }
    }

    @Test func everyQualityFlagHasTextAndAnIcon() {
        // Text as well as colour for status.
        for flag in QualityFlag.allCases {
            #expect(!flag.message.isEmpty && !flag.symbolName.isEmpty)
        }
    }

    @Test func everyFailureAndIssueIsExplained() {
        let failures: [RecordingFailure] = [.microphoneUnavailable, .tooShort, .audioServicesReset, .recordingFailed("x")]
        for failure in failures { #expect(!failure.message.isEmpty) }
        let issues: [TranscriptionIssue] = [.unsupportedLocale, .assetsNotInstalled, .permissionDenied, .permissionNeeded, .engineUnavailable, .noSpeechDetected, .failed("x")]
        for issue in issues { #expect(!issue.message.isEmpty) }
    }

    @Test func recordingIsAlwaysSaidToBeKeptWhenTranscriptionFails() {
        let issues: [TranscriptionIssue] = [.unsupportedLocale, .assetsNotInstalled, .permissionDenied, .permissionNeeded, .engineUnavailable, .failed("x")]
        for issue in issues { #expect(issue.message.contains("recording is saved"), "\(issue)") }
    }

    @Test func everyUnavailableSpeechStateHasABanner() {
        let states: [SpeechAvailability] = [.needsDownload, .permissionRequired, .permissionDenied, .unsupportedLocale, .unavailable]
        for state in states { #expect(state.bannerMessage != nil) }
        #expect(SpeechAvailability.needsDownload.actionTitle == "Download British English")
        #expect(SpeechAvailability.unavailable.actionTitle == nil)
    }
}

enum StateMachineSamples {
    static let audio = RecordedAudio(fileName: "a", duration: 3)
    static let transcript = Transcript(text: "x", localeIdentifier: "en-GB", engine: .fake)
    static let phases: [RecordingPhase] = [
        .idle, .requestingPermission, .permissionDenied, .preparing, .recording(startedAt: Date()), .stopping,
        .transcribing(audio), .analysing(audio, .transcript(transcript)),
        .report(SessionReport(scenarioID: "s", startedAt: Date(), audio: audio, transcript: transcript, transcriptionIssue: nil, metrics: SpeechMetrics(duration: 3))),
        .failed(.tooShort),
    ]
}
