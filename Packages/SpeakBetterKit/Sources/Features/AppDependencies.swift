import Foundation
import Domain

/// Everything the view models need from the outside world, as small domain
/// protocols (dependency inversion). The app target fills this with the Apple
/// adapters; previews and tests fill it with fakes.
public struct AppDependencies: Sendable {
    public var microphonePermission: any MicrophonePermissionService
    public var recorder: any AudioRecordingService
    public var audioEvents: any AudioSessionEventSource
    public var playback: any AudioPlaybackService
    public var speechSetup: any SpeechSetupService
    public var transcription: any SpeechTranscriptionService
    public var profiles: any ProfileRepository
    public var sessions: any PracticeSessionRepository
    public var now: @Sendable () -> Date
    public var calendar: Calendar
    /// Shown on Today when practice can't be kept, for example if local storage failed to open.
    public var storageWarning: String?

    public init(
        microphonePermission: any MicrophonePermissionService,
        recorder: any AudioRecordingService,
        audioEvents: any AudioSessionEventSource,
        playback: any AudioPlaybackService,
        speechSetup: any SpeechSetupService,
        transcription: any SpeechTranscriptionService,
        profiles: any ProfileRepository,
        sessions: any PracticeSessionRepository,
        now: @escaping @Sendable () -> Date = { Date() },
        calendar: Calendar = .current,
        storageWarning: String? = nil
    ) {
        self.microphonePermission = microphonePermission
        self.recorder = recorder
        self.audioEvents = audioEvents
        self.playback = playback
        self.speechSetup = speechSetup
        self.transcription = transcription
        self.profiles = profiles
        self.sessions = sessions
        self.now = now
        self.calendar = calendar
        self.storageWarning = storageWarning
    }

    /// Convenience for adapters that each cover a whole area (audio, speech, storage).
    public init(
        recorder: some MicrophonePermissionService & AudioRecordingService & AudioSessionEventSource,
        playback: any AudioPlaybackService,
        speech: some SpeechSetupService & SpeechTranscriptionService,
        repository: some ProfileRepository & PracticeSessionRepository,
        now: @escaping @Sendable () -> Date = { Date() },
        calendar: Calendar = .current,
        storageWarning: String? = nil
    ) {
        self.init(
            microphonePermission: recorder, recorder: recorder, audioEvents: recorder,
            playback: playback,
            speechSetup: speech, transcription: speech,
            profiles: repository, sessions: repository,
            now: now, calendar: calendar, storageWarning: storageWarning
        )
    }
}

extension AppDependencies {
    /// Fully in-memory dependencies with canned results, for previews and demo mode.
    public static func preview(transcriptText: String = "Morning! Yes, I went to the seaside with my sister. Erm, it was a bit windy but lovely. How about you?") -> AppDependencies {
        AppDependencies(
            recorder: FakeAudioRecorder(),
            playback: FakePlayback(),
            speech: FakeSpeechRecognizer(result: .success(transcriptText)),
            repository: InMemoryLearningRepository()
        )
    }
}
