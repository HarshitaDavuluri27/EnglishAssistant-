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

// Contracts are small and focused (interface segregation): a type depends only on
// the abilities it uses. One Apple adapter may conform to several of them.

public protocol MicrophonePermissionService: Sendable {
    func microphonePermission() async -> MicrophonePermission
    /// Shows the system prompt if needed. Returns true when access is granted.
    func requestMicrophonePermission() async -> Bool
}

public protocol AudioRecordingService: Sendable {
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
}

public protocol AudioSessionEventSource: Sendable {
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

public protocol SpeechSetupService: Sendable {
    func availability(for locale: Locale) async -> SpeechAvailability
    /// Requests permission or downloads language assets as needed. Returns the new availability.
    func makeReady(for locale: Locale) async -> SpeechAvailability
}

public protocol SpeechTranscriptionService: Sendable {
    /// Transcribes a finished recording. Throws `TranscriptionIssue`.
    func transcribe(_ audio: RecordedAudio, locale: Locale) async throws -> Transcript
}

/// Everything about speech recognition in one name, for adapters that do both.
public typealias SpeechRecognitionProvider = SpeechSetupService & SpeechTranscriptionService

public protocol ProfileRepository: Sendable {
    func loadProfile() async throws -> LearningProfile
    func saveProfile(_ profile: LearningProfile) async throws
}

public protocol PracticeSessionRepository: Sendable {
    func save(_ session: PracticeSession) async throws
    /// Most recent first.
    func recentSessions(limit: Int) async throws -> [PracticeSession]
    func deleteSession(id: UUID) async throws
}

/// Profile and session storage together, for adapters that do both.
public typealias LearningRepository = ProfileRepository & PracticeSessionRepository

extension SpeechAvailability {
    /// How useful a state is to show the learner, highest first: a state they can act on
    /// beats one they can't. Used to combine several engines into one answer.
    public var actionability: Int {
        switch self {
        case .ready: 6
        case .needsDownload: 5
        case .permissionRequired: 4
        case .permissionDenied: 3
        case .unsupportedLocale: 2
        case .unavailable: 1
        }
    }

    /// The best state across several engines, in their preference order.
    /// A ready engine always wins; ties go to the earlier (preferred) engine.
    public static func combined(_ states: [SpeechAvailability]) -> SpeechAvailability {
        states.enumerated()
            .max { a, b in
                a.element.actionability == b.element.actionability ? a.offset > b.offset : a.element.actionability < b.element.actionability
            }?.element ?? .unavailable
    }

    /// Why transcription can't run in this state, or nil when it can.
    public var transcriptionIssue: TranscriptionIssue? {
        switch self {
        case .ready: nil
        case .needsDownload: .assetsNotInstalled
        case .permissionRequired: .permissionNeeded
        case .permissionDenied: .permissionDenied
        case .unsupportedLocale: .unsupportedLocale
        case .unavailable: .engineUnavailable
        }
    }
}
