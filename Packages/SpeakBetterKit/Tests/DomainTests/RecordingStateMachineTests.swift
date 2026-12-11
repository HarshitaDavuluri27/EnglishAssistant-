import Foundation
import Testing
@testable import Domain

@Suite("Recording state machine")
struct RecordingStateMachineTests {
    let now = Date(timeIntervalSince1970: 1_000)
    let audio = RecordedAudio(fileName: "a.m4a", duration: 4)
    let transcript = Transcript(text: "Hello there", localeIdentifier: "en-GB", engine: .fake)

    func run(_ events: [RecordingEvent], from start: RecordingPhase = .idle) -> RecordingPhase? {
        var phase: RecordingPhase? = start
        for event in events {
            guard let current = phase else { return nil }
            phase = RecordingStateMachine.transition(from: current, on: event)
        }
        return phase
    }

    @Test func happyPathReachesAnalysing() {
        let phase = run([.startRequested, .permissionGranted, .prepared(at: now), .stopRequested, .captured(audio), .transcribed(transcript)])
        #expect(phase == .analysing(audio, .transcript(transcript)))
    }

    @Test func analysedProducesReport() {
        let report = SessionReport(scenarioID: "x", startedAt: now, audio: audio, transcript: transcript, transcriptionIssue: nil, metrics: SpeechMetrics(duration: 4))
        let phase = RecordingStateMachine.transition(from: .analysing(audio, .transcript(transcript)), on: .analysed(report))
        #expect(phase == .report(report))
    }

    @Test func deniedPermissionStops() {
        #expect(run([.startRequested, .permissionDenied]) == .permissionDenied)
    }

    @Test func canRetryAfterDenial() {
        #expect(run([.startRequested], from: .permissionDenied) == .requestingPermission)
    }

    @Test func interruptionStopsAndKeepsAudio() {
        let phase = run([.startRequested, .permissionGranted, .prepared(at: now), .interrupted])
        #expect(phase == .stopping)
    }

    @Test func veryShortRecordingFails() {
        let tiny = RecordedAudio(fileName: "t.m4a", duration: 0.2)
        #expect(RecordingStateMachine.transition(from: .stopping, on: .captured(tiny)) == .failed(.tooShort))
    }

    @Test func missingTranscriptStillGoesToAnalysis() {
        let phase = RecordingStateMachine.transition(from: .transcribing(audio), on: .transcriptionUnavailable(.assetsNotInstalled))
        #expect(phase == .analysing(audio, .unavailable(.assetsNotInstalled)))
    }

    @Test func emptyTranscriptCountsAsNoSpeech() {
        let empty = Transcript(text: "  ", localeIdentifier: "en-GB", engine: .fake)
        let phase = RecordingStateMachine.transition(from: .transcribing(audio), on: .transcribed(empty))
        #expect(phase == .analysing(audio, .unavailable(.noSpeechDetected)))
    }

    @Test(arguments: [
        RecordingPhase.requestingPermission, .preparing, .recording(startedAt: Date(timeIntervalSince1970: 0)), .stopping,
    ])
    func activePhasesCanBeCancelled(phase: RecordingPhase) {
        #expect(RecordingStateMachine.transition(from: phase, on: .cancelRequested) == .idle)
    }

    @Test func idleCannotBeCancelled() {
        #expect(RecordingStateMachine.transition(from: .idle, on: .cancelRequested) == nil)
    }

    @Test func stopIsIgnoredWhenNotRecording() {
        #expect(RecordingStateMachine.transition(from: .idle, on: .stopRequested) == nil)
        #expect(RecordingStateMachine.transition(from: .preparing, on: .stopRequested) == nil)
    }

    @Test func lateResultsAfterCancelAreIgnored() {
        #expect(RecordingStateMachine.transition(from: .idle, on: .transcribed(transcript)) == nil)
        #expect(RecordingStateMachine.transition(from: .idle, on: .captured(audio)) == nil)
    }

    @Test func prepareFailureIsReported() {
        #expect(run([.startRequested, .permissionGranted, .prepareFailed(.microphoneUnavailable)]) == .failed(.microphoneUnavailable))
    }

    @Test func resetReturnsToIdle() {
        #expect(RecordingStateMachine.transition(from: .failed(.tooShort), on: .reset) == .idle)
    }
}
