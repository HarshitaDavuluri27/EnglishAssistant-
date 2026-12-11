import Foundation

// Provider contracts. Infrastructure implements these with Apple frameworks;
// tests and previews implement them with fakes. Nothing here imports a vendor SDK.

public enum MicrophonePermission: Equatable, Sendable {
    case undetermined, granted, denied
}

/// Things the audio system tells us while recording.
public enum AudioSessionEvent: Equatable, Sendable {
    /// A call, alarm or Siri took the microphone.
    case interruptionBegan
    case interruptionEnded
    /// The input device went away, for example headphones were unplugged.
    case inputRouteLost
    /// Media services restarted; any recording in progress is lost.
    case mediaServicesReset
}

public protocol AudioRecordingService: Sendable {
    func microphonePermission() async -> MicrophonePermission
    /// Shows the system prompt if needed. Returns true when access is granted.
    func requestMicrophonePermission() async -> Bool
    /// Configures the audio session and creates a new file. Throws when no input is available.
    func prepare() async throws
    func start() async throws
    /// Current average input level in dBFS, or nil when not recording.
    func currentLevel() async -> Float?
    /// Stops and returns the finished recording. Level samples are filled in by the caller.
    func stop() async throws -> RecordedAudio
    /// Stops and deletes the file in progress.
    func cancel() async
    /// Deletes a finished recording that won't be kept (too short, cancelled, not saved).
    func discard(_ audio: RecordedAudio) async
    /// Interruptions and route changes. Each call returns a new stream.
    func events() -> AsyncStream<AudioSessionEvent>
}

public protocol AudioPlaybackService: Sendable {
    func play(_ audio: RecordedAudio) async throws
    func stop() async
}

/// How ready on-device speech recognition is for a locale.
public enum SpeechAvailability: Equatable, Sendable {
    case ready(TranscriptionEngine)
    /// The engine exists but the language model for this locale must be downloaded first.
    case needsDownload
    /// The older recogniser needs the speech recognition permission.
    case permissionRequired
    case permissionDenied
    case unsupportedLocale
    /// No on-device recogniser is available on this device.
    case unavailable

    public var canTranscribe: Bool {
        if case .ready = self { return true }
        return false
    }
}

/// Why a transcript could not be produced. The recording is still kept.
public enum TranscriptionIssue: Error, Codable, Equatable, Sendable {
    case unsupportedLocale
    case assetsNotInstalled
    case permissionDenied
    /// Speech permission hasn't been asked for yet.
    case permissionNeeded
    case engineUnavailable
    case noSpeechDetected
    case failed(String)
}

public protocol SpeechRecognitionProvider: Sendable {
    func availability(for locale: Locale) async -> SpeechAvailability
    /// Requests permission or downloads language assets as needed. Returns the new availability.
    func makeReady(for locale: Locale) async -> SpeechAvailability
    /// Transcribes a finished recording. Throws `TranscriptionIssue`.
    func transcribe(_ audio: RecordedAudio, locale: Locale) async throws -> Transcript
}

public protocol LearningRepository: Sendable {
    func loadProfile() async throws -> LearningProfile
    func saveProfile(_ profile: LearningProfile) async throws
    func save(_ session: PracticeSession) async throws
    /// Most recent first.
    func recentSessions(limit: Int) async throws -> [PracticeSession]
    func deleteSession(id: UUID) async throws
}
