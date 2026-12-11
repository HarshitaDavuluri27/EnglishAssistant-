import Foundation
import Domain

// Plain-English wording for domain states, kept out of the views so it can be tested.

extension RecordingPhase {
    public var statusText: String {
        switch self {
        case .idle: "Press and hold the microphone to answer"
        case .requestingPermission: "Asking for microphone access…"
        case .permissionDenied: "Microphone access is turned off"
        case .preparing: "Getting ready…"
        case .recording: "Listening… let go when you've finished"
        case .stopping: "Finishing the recording…"
        case .transcribing: "Writing down what you said…"
        case .analysing: "Checking your answer…"
        case .report: "Here's how it went"
        case .failed(let failure): failure.message
        }
    }
}

extension RecordingFailure {
    public var message: String {
        switch self {
        case .microphoneUnavailable: "The microphone isn't available right now. Check nothing else is using it and try again."
        case .tooShort: "That was very short. Press and hold while you speak, then let go."
        case .audioServicesReset: "The iPhone's audio restarted, so that recording was lost. Please try again."
        case .recordingFailed(let detail): "Recording stopped unexpectedly (\(detail)). Please try again."
        }
    }
}

extension TranscriptionIssue {
    public var message: String {
        switch self {
        case .unsupportedLocale: "British English transcription isn't supported on this iPhone. Your recording is saved and you can replay it."
        case .assetsNotInstalled: "The British English speech model isn't downloaded yet, so there's no transcript this time. Your recording is saved."
        case .permissionDenied: "Speech recognition is turned off in Settings, so there's no transcript. Your recording is saved."
        case .permissionNeeded: "Tap \"Allow speech recognition\" above to see transcripts. Your recording is saved."
        case .engineUnavailable: "On-device transcription isn't available right now. Your recording is saved."
        case .noSpeechDetected: "No speech was recognised. Try speaking a little closer to the microphone."
        case .failed(let detail): "Transcription didn't work this time (\(detail)). Your recording is saved."
        }
    }
}

extension SpeechAvailability {
    /// Nil when everything is ready and nothing needs saying.
    public var bannerMessage: String? {
        switch self {
        case .ready: nil
        case .needsDownload: "Download the British English speech model to see transcripts. It's free and stays on your iPhone."
        case .permissionRequired: "Allow speech recognition to see transcripts of what you say. It runs on your iPhone."
        case .permissionDenied: "Speech recognition is turned off. You can still record and replay, or turn it on in Settings."
        case .unsupportedLocale: "British English transcription isn't supported on this iPhone. You can still record and replay."
        case .unavailable: "Transcripts aren't available on this iPhone. You can still record and replay your answers."
        }
    }

    public var actionTitle: String? {
        switch self {
        case .needsDownload: "Download British English"
        case .permissionRequired: "Allow speech recognition"
        case .permissionDenied: "Open Settings"
        default: nil
        }
    }
}

extension QualityFlag {
    public var message: String {
        switch self {
        case .tooShortForPace: "Too short to measure pace"
        case .possibleSilence: "Very quiet input. Check the microphone"
        case .noTranscript: "No transcript"
        case .fewWords: "Only a few words recognised"
        case .interrupted: "Recording was interrupted"
        case .fillersMayBeUndercounted: "Some fillers may not be transcribed"
        }
    }

    public var symbolName: String {
        switch self {
        case .tooShortForPace: "timer"
        case .possibleSilence: "speaker.slash"
        case .noTranscript: "text.badge.xmark"
        case .fewWords: "text.word.spacing"
        case .interrupted: "phone.down"
        case .fillersMayBeUndercounted: "info.circle"
        }
    }
}

public enum Formatters {
    public static func duration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
