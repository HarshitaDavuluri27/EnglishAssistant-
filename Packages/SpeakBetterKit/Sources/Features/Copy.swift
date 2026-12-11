import Foundation
import Domain

// Plain-English wording for domain states, kept out of the views so it can be tested.

extension RecordingPhase {
    public var statusText: String {
        switch self {
        case .idle: Strings.Report.pressAndHoldTheMicrophone
        case .requestingPermission: Strings.Report.askingForMicrophoneAccess
        case .permissionDenied: Strings.Report.microphoneAccessIsTurnedOff
        case .preparing: Strings.Report.gettingReady
        case .recording: Strings.Report.listeningLetGoWhenYouve
        case .stopping: Strings.Report.finishingTheRecording
        case .transcribing: Strings.Report.writingDownWhatYouSaid
        case .analysing: Strings.Report.checkingYourAnswer
        case .report: Strings.Report.heresHowItWent
        case .failed(let failure): failure.message
        }
    }
}

extension RecordingFailure {
    public var message: String {
        switch self {
        case .microphoneUnavailable: Strings.Report.theMicrophoneIsntAvailableRight
        case .tooShort: Strings.Report.thatWasVeryShortPress
        case .audioServicesReset: Strings.Report.theIphonesAudioRestartedSo
        case .recordingFailed(let detail): Strings.Report.recordingStoppedUnexpectedlyPleaseTry(detail)
        }
    }
}

extension TranscriptionIssue {
    public var message: String {
        switch self {
        case .unsupportedLocale: Strings.Report.britishEnglishTranscriptionIsntSupported
        case .assetsNotInstalled: Strings.Report.theBritishEnglishSpeechModel
        case .permissionDenied: Strings.Report.speechRecognitionIsTurnedOff
        case .permissionNeeded: Strings.Report.tapAllowSpeechRecognitionAbove
        case .engineUnavailable: Strings.Report.onDeviceTranscriptionIsntAvailable
        case .noSpeechDetected: Strings.Report.noSpeechWasRecognisedTry
        case .failed(let detail): Strings.Report.transcriptionDidntWorkThisTime(detail)
        }
    }
}

extension SpeechAvailability {
    /// Nil when everything is ready and nothing needs saying.
    public var bannerMessage: String? {
        switch self {
        case .ready: nil
        case .needsDownload: Strings.Report.downloadTheBritishEnglishSpeech
        case .permissionRequired: Strings.Report.allowSpeechRecognitionToSee
        case .permissionDenied: Strings.Report.speechRecognitionIsTurnedOff2
        case .unsupportedLocale: Strings.Report.britishEnglishTranscriptionIsntSupported2
        case .unavailable: Strings.Report.transcriptsArentAvailableOnThis
        }
    }

    public var actionTitle: String? {
        switch self {
        case .needsDownload: Strings.Report.downloadBritishEnglish
        case .permissionRequired: Strings.Report.allowSpeechRecognition
        case .permissionDenied: Strings.Report.openSettings
        default: nil
        }
    }
}

extension QualityFlag {
    public var message: String {
        switch self {
        case .tooShortForPace: Strings.Report.tooShortToMeasurePace
        case .possibleSilence: Strings.Report.veryQuietInputCheckThe
        case .noTranscript: Strings.Report.noTranscript
        case .fewWords: Strings.Report.onlyAFewWordsRecognised
        case .interrupted: Strings.Report.recordingWasInterrupted
        case .fillersMayBeUndercounted: Strings.Report.someFillersMayNotBe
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
        Duration.seconds(Int(seconds.rounded())).formatted(.time(pattern: .minuteSecond))
    }
}
