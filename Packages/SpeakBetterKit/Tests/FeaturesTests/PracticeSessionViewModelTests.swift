import Foundation
import Testing
@testable import Domain
@testable import Features

@MainActor
@Suite("Practice session view model")
struct PracticeSessionViewModelTests {
    let scenario = ScenarioCatalogue.all[0]

    func makeModel(
        recorder: FakeAudioRecorder = FakeAudioRecorder(),
        speech: FakeSpeechRecognizer = FakeSpeechRecognizer(result: .success("I went to the coast with my sister and it was lovely")),
        repository: InMemoryLearningRepository = InMemoryLearningRepository()
    ) -> PracticeSessionViewModel {
        let deps = AppDependencies(recorder: recorder, playback: FakePlayback(), speech: speech, repository: repository)
        return PracticeSessionViewModel(scenario: scenario, dependencies: deps)
    }

    @Test func fullTurnProducesReportAndSavesSession() async throws {
        let repository = InMemoryLearningRepository()
        let model = makeModel(repository: repository)

        await model.beginRecording()
        #expect(model.phase.isRecording)

        await model.endRecording()
        guard case .report(let report) = model.phase else {
            Issue.record("Expected a report, got \(model.phase)")
            return
        }
        #expect(report.transcript?.text.hasPrefix("I went") == true)
        #expect(report.metrics.wordCount == 12)
        #expect(report.scenarioID == scenario.id)

        let saved = try await repository.recentSessions(limit: 10)
        #expect(saved.count == 1)
        #expect(saved.first?.id == report.id)
    }

    @Test func askingForPermissionWhenUndetermined() async {
        let recorder = FakeAudioRecorder(permission: .undetermined, grantOnRequest: true)
        let model = makeModel(recorder: recorder)
        await model.beginRecording()
        #expect(model.phase.isRecording)
    }

    @Test func refusedPermissionShowsDeniedState() async {
        let recorder = FakeAudioRecorder(permission: .undetermined, grantOnRequest: false)
        let model = makeModel(recorder: recorder)
        await model.beginRecording()
        #expect(model.phase == .permissionDenied)
    }

    @Test func missingMicrophoneFailsGracefully() async {
        let recorder = FakeAudioRecorder(prepareError: .microphoneUnavailable)
        let model = makeModel(recorder: recorder)
        await model.beginRecording()
        #expect(model.phase == .failed(.microphoneUnavailable))
    }

    @Test func transcriptionProblemStillGivesAReport() async {
        let speech = FakeSpeechRecognizer(result: .failure(.assetsNotInstalled))
        let model = makeModel(speech: speech)
        await model.beginRecording()
        await model.endRecording()
        guard case .report(let report) = model.phase else {
            Issue.record("Expected a report, got \(model.phase)")
            return
        }
        #expect(report.transcript == nil)
        #expect(report.transcriptionIssue == .assetsNotInstalled)
        #expect(report.metrics.flags.contains(.noTranscript))
    }

    @Test func accidentalTapIsTooShort() async {
        let recorder = FakeAudioRecorder(recordedDuration: 0.1)
        let speech = FakeSpeechRecognizer(result: .success("hi"))
        let model = makeModel(recorder: recorder, speech: speech)
        await model.beginRecording()
        await model.endRecording()
        #expect(model.phase == .failed(.tooShort))
        #expect(await speech.transcribeCount == 0)
    }

    @Test func cancelDiscardsTheRecording() async throws {
        let recorder = FakeAudioRecorder()
        let repository = InMemoryLearningRepository()
        let model = makeModel(recorder: recorder, repository: repository)
        await model.beginRecording()
        await model.cancel()
        #expect(model.phase == .idle)
        #expect(await recorder.cancelCount == 1)
        #expect(try await repository.recentSessions(limit: 10).isEmpty)
    }

    @Test func interruptionKeepsWhatWasSaid() async throws {
        let recorder = FakeAudioRecorder()
        let model = makeModel(recorder: recorder)
        await model.beginRecording()

        // Wait for the model to start listening for audio session events.
        for _ in 0..<100 where await !recorder.hasEventListeners {
            try await Task.sleep(for: .milliseconds(10))
        }
        await recorder.send(.interruptionBegan)
        for _ in 0..<200 {
            if case .report = model.phase { break }
            try await Task.sleep(for: .milliseconds(10))
        }
        guard case .report(let report) = model.phase else {
            Issue.record("Expected a report after interruption, got \(model.phase)")
            return
        }
        #expect(report.audio.wasInterrupted)
        #expect(report.metrics.flags.contains(.interrupted))
        // The transcript must survive: stopping must not cancel its own work.
        #expect(report.transcript != nil)
    }

    @Test func quickTapReleasedBeforeStartStillStops() async throws {
        let recorder = FakeAudioRecorder(recordedDuration: 0.2)
        let model = makeModel(recorder: recorder)
        // Release is handled before the press task has done anything.
        model.pressBegan()
        model.pressEnded()
        for _ in 0..<200 where model.phase.isActive || model.phase == .idle {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.phase == .failed(.tooShort))
        #expect(await recorder.stopCount == 1)
    }

    @Test func tooShortRecordingIsDeleted() async {
        let recorder = FakeAudioRecorder(recordedDuration: 0.1)
        let model = makeModel(recorder: recorder)
        await model.beginRecording()
        await model.endRecording()
        #expect(model.phase == .failed(.tooShort))
        #expect(await recorder.discarded.count == 1)
    }

    @Test func savedRecordingIsKept() async {
        let recorder = FakeAudioRecorder()
        let model = makeModel(recorder: recorder)
        await model.beginRecording()
        await model.endRecording()
        model.reset()
        await model.beginRecording()
        #expect(await recorder.discarded.isEmpty)
    }

    @Test func leavingTheScreenOnlyCancelsWhileRecording() async {
        let recorder = FakeAudioRecorder()
        let model = makeModel(recorder: recorder)
        await model.cancelIfRecording()
        #expect(await recorder.cancelCount == 0)
        await model.beginRecording()
        await model.cancelIfRecording()
        #expect(model.phase == .idle)
        #expect(await recorder.cancelCount == 1)
    }

    @Test func toggleWorksForVoiceOver() async {
        let model = makeModel()
        await model.toggleRecording()
        #expect(model.phase.isRecording)
        await model.toggleRecording()
        if case .report = model.phase {} else { Issue.record("Expected a report, got \(model.phase)") }
    }

    @Test func resetAfterReport() async {
        let model = makeModel()
        await model.beginRecording()
        await model.endRecording()
        model.reset()
        #expect(model.phase == .idle)
    }

    @Test func speechSetupUpdatesAvailability() async {
        let speech = FakeSpeechRecognizer(result: .success("x"), availability: .needsDownload, availabilityAfterSetup: .ready(.fake))
        let model = makeModel(speech: speech)
        await model.refreshSpeechAvailability()
        #expect(model.speechAvailability == .needsDownload)
        await model.prepareSpeech()
        #expect(model.speechAvailability == .ready(.fake))
    }

    @Test func meterNormalisation() {
        #expect(AudioLevelMeter.normalised(-160) == 0)
        #expect(AudioLevelMeter.normalised(0) == 1)
        #expect(AudioLevelMeter.normalised(-30) == 0.5)
    }
}

@Suite("Copy")
struct CopyTests {
    @Test func durationFormatting() {
        #expect(Formatters.duration(0) == "0:00")
        #expect(Formatters.duration(65.4) == "1:05")
    }

    @Test func readyNeedsNoBanner() {
        #expect(SpeechAvailability.ready(.speechAnalyzer).bannerMessage == nil)
        #expect(SpeechAvailability.needsDownload.actionTitle != nil)
    }
}
