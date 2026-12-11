import Foundation

/// Where a push-to-talk recording is in its life.
///
/// idle → requestingPermission → preparing → recording → stopping → transcribing → analysing → report
///
/// Any active phase can be cancelled back to idle. Failures and permission
/// refusal are terminal until the learner tries again.
public enum RecordingPhase: Equatable, Sendable {
    case idle
    case requestingPermission
    case permissionDenied
    case preparing
    case recording(startedAt: Date)
    case stopping
    case transcribing(RecordedAudio)
    case analysing(RecordedAudio, TranscriptOutcome)
    case report(SessionReport)
    case failed(RecordingFailure)

    /// True while the microphone or a processing step is busy.
    public var isActive: Bool {
        switch self {
        case .requestingPermission, .preparing, .recording, .stopping, .transcribing, .analysing: true
        case .idle, .permissionDenied, .report, .failed: false
        }
    }

    public var isRecording: Bool {
        if case .recording = self { return true }
        return false
    }
}

public enum TranscriptOutcome: Equatable, Sendable {
    case transcript(Transcript)
    case unavailable(TranscriptionIssue)
}

public enum RecordingFailure: Error, Equatable, Sendable {
    case microphoneUnavailable
    /// Shorter than `RecordingStateMachine.minimumDuration`.
    case tooShort
    /// The system reset audio services and the recording was lost.
    case audioServicesReset
    case recordingFailed(String)
}

public enum RecordingEvent: Equatable, Sendable {
    case startRequested
    case permissionGranted
    case permissionDenied
    case prepared(at: Date)
    case prepareFailed(RecordingFailure)
    case stopRequested
    case interrupted
    case recordingFailed(RecordingFailure)
    case captured(RecordedAudio)
    case transcribed(Transcript)
    case transcriptionUnavailable(TranscriptionIssue)
    case analysed(SessionReport)
    case cancelRequested
    case reset
}

public enum RecordingStateMachine {
    /// Recordings shorter than this are treated as accidental taps.
    public static let minimumDuration: TimeInterval = 0.6

    /// Returns the next phase, or nil when the event does not apply to the current phase.
    public static func transition(from phase: RecordingPhase, on event: RecordingEvent) -> RecordingPhase? {
        switch (phase, event) {
        // Starting (also used for "try again" from a finished or failed state)
        case (.idle, .startRequested), (.permissionDenied, .startRequested),
             (.failed, .startRequested), (.report, .startRequested):
            return .requestingPermission

        case (.requestingPermission, .permissionGranted):
            return .preparing
        case (.requestingPermission, .permissionDenied):
            return .permissionDenied

        case (.preparing, .prepared(let date)):
            return .recording(startedAt: date)
        case (.preparing, .prepareFailed(let failure)):
            return .failed(failure)

        // Stopping
        case (.recording, .stopRequested), (.recording, .interrupted):
            return .stopping
        case (.recording, .recordingFailed(let failure)), (.stopping, .recordingFailed(let failure)):
            return .failed(failure)

        case (.stopping, .captured(let audio)):
            return audio.duration < minimumDuration ? .failed(.tooShort) : .transcribing(audio)

        // Processing
        case (.transcribing(let audio), .transcribed(let transcript)):
            return .analysing(audio, transcript.isEmpty ? .unavailable(.noSpeechDetected) : .transcript(transcript))
        case (.transcribing(let audio), .transcriptionUnavailable(let issue)):
            return .analysing(audio, .unavailable(issue))
        case (.analysing, .analysed(let report)):
            return .report(report)

        // Leaving
        case (let current, .cancelRequested) where current.isActive:
            return .idle
        case (.report, .reset), (.failed, .reset), (.permissionDenied, .reset):
            return .idle

        default:
            return nil
        }
    }
}
