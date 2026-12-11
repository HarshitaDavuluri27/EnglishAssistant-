import Foundation
import Domain

// Fakes used by SwiftUI previews, demo mode and unit tests. They never touch hardware.

public actor FakeAudioRecorder: MicrophonePermissionService, AudioRecordingService, AudioSessionEventSource {
    public var permission: MicrophonePermission
    public var grantOnRequest: Bool
    public var prepareError: RecordingFailure?
    public var recordedDuration: TimeInterval
    public var level: Float
    public private(set) var cancelCount = 0
    public private(set) var stopCount = 0
    public private(set) var discarded: [RecordedAudio] = []
    public private(set) var startCount = 0
    private var isRecording = false
    private var continuations: [AsyncStream<AudioSessionEvent>.Continuation] = []

    public init(
        permission: MicrophonePermission = .granted,
        grantOnRequest: Bool = true,
        prepareError: RecordingFailure? = nil,
        recordedDuration: TimeInterval = 12,
        level: Float = -22
    ) {
        self.permission = permission
        self.grantOnRequest = grantOnRequest
        self.prepareError = prepareError
        self.recordedDuration = recordedDuration
        self.level = level
    }

    public func microphonePermission() async -> MicrophonePermission { permission }

    public func requestMicrophonePermission() async -> Bool {
        permission = grantOnRequest ? .granted : .denied
        return grantOnRequest
    }

    public func prepare() async throws {
        if let prepareError { throw prepareError }
    }

    public func start() async throws {
        isRecording = true
        startCount += 1
    }

    public func currentLevel() async -> Float? { isRecording ? level : nil }

    public func stop() async throws -> RecordedAudio {
        isRecording = false
        stopCount += 1
        return RecordedAudio(fileName: "fake-\(UUID().uuidString).m4a", duration: recordedDuration)
    }

    public func cancel() async {
        isRecording = false
        cancelCount += 1
    }

    public func discard(_ audio: RecordedAudio) async {
        discarded.append(audio)
    }

    nonisolated public func events() -> AsyncStream<AudioSessionEvent> {
        let (stream, continuation) = AsyncStream<AudioSessionEvent>.makeStream()
        Task { await self.register(continuation) }
        return stream
    }

    private func register(_ continuation: AsyncStream<AudioSessionEvent>.Continuation) {
        continuations.append(continuation)
    }

    /// Simulates a phone call or route change.
    public func send(_ event: AudioSessionEvent) {
        continuations.forEach { $0.yield(event) }
    }

    public var hasEventListeners: Bool { !continuations.isEmpty }

    public func setRecordedDuration(_ duration: TimeInterval) { recordedDuration = duration }
    public func setLevel(_ level: Float) { self.level = level }
}

public actor FakeSpeechRecognizer: SpeechSetupService, SpeechTranscriptionService {
    public var result: Result<String, TranscriptionIssue>
    public var currentAvailability: SpeechAvailability
    public var availabilityAfterSetup: SpeechAvailability
    public private(set) var transcribeCount = 0
    public private(set) var lastLocale: Locale?

    public init(
        result: Result<String, TranscriptionIssue>,
        availability: SpeechAvailability = .ready(.fake),
        availabilityAfterSetup: SpeechAvailability = .ready(.fake)
    ) {
        self.result = result
        self.currentAvailability = availability
        self.availabilityAfterSetup = availabilityAfterSetup
    }

    public func availability(for locale: Locale) async -> SpeechAvailability { currentAvailability }

    public func makeReady(for locale: Locale) async -> SpeechAvailability {
        currentAvailability = availabilityAfterSetup
        return currentAvailability
    }

    public func transcribe(_ audio: RecordedAudio, locale: Locale) async throws -> Transcript {
        transcribeCount += 1
        lastLocale = locale
        // Like the real engines, give up when the calling task is cancelled.
        if Task.isCancelled { throw TranscriptionIssue.failed("cancelled") }
        switch result {
        case .success(let text):
            return Transcript(text: text, localeIdentifier: locale.identifier, engine: .fake)
        case .failure(let issue):
            throw issue
        }
    }
}

public actor FakePlayback: AudioPlaybackService {
    public private(set) var played: [RecordedAudio] = []
    public init() {}
    public func play(_ audio: RecordedAudio) async throws { played.append(audio) }
    public func stop() async {}
}

public actor InMemoryLearningRepository: ProfileRepository, PracticeSessionRepository {
    private var profile: LearningProfile
    private var sessions: [PracticeSession]

    public init(profile: LearningProfile = .default, sessions: [PracticeSession] = []) {
        self.profile = profile
        self.sessions = sessions
    }

    public func loadProfile() async throws -> LearningProfile { profile }
    public func saveProfile(_ profile: LearningProfile) async throws { self.profile = profile }

    public func save(_ session: PracticeSession) async throws {
        sessions.removeAll { $0.id == session.id }
        sessions.append(session)
    }

    public func recentSessions(limit: Int) async throws -> [PracticeSession] {
        Array(sessions.sorted { $0.startedAt > $1.startedAt }.prefix(limit))
    }

    public func deleteSession(id: UUID) async throws {
        sessions.removeAll { $0.id == id }
    }
}

public struct FixedLanguageModelStatus: LanguageModelStatusService {
    public var value: LanguageModelAvailability
    public init(_ value: LanguageModelAvailability) { self.value = value }
    public func availability() async -> LanguageModelAvailability { value }
}

public actor InMemoryProgressStore: PracticeResultRepository, LessonProgressRepository, WritingRepository, ExpressionRepository {
    private var storedResults: [PracticeResult]
    private var storedCompletions: [LessonCompletion]
    private var storedSubmissions: [WritingSubmission]

    public init(results: [PracticeResult] = [], completions: [LessonCompletion] = [], submissions: [WritingSubmission] = []) {
        storedResults = results
        storedCompletions = completions
        storedSubmissions = submissions
    }

    public func saveResult(_ result: PracticeResult) async throws {
        storedResults.removeAll { $0.id == result.id }
        storedResults.append(result)
    }

    public func results(limit: Int) async throws -> [PracticeResult] {
        Array(storedResults.sorted { $0.date > $1.date }.prefix(limit))
    }

    public func completions() async throws -> [LessonCompletion] {
        storedCompletions.sorted { $0.date > $1.date }
    }

    public func saveCompletion(_ completion: LessonCompletion) async throws {
        storedCompletions.removeAll { $0.id == completion.id }
        storedCompletions.append(completion)
    }

    public func saveSubmission(_ submission: WritingSubmission) async throws {
        storedSubmissions.removeAll { $0.id == submission.id }
        storedSubmissions.append(submission)
    }

    public func submissions(limit: Int) async throws -> [WritingSubmission] {
        Array(storedSubmissions.sorted { $0.date > $1.date }.prefix(limit))
    }

    // My English. Newest change first.
    private var storedExpressions: [SavedExpression] = []

    public func expressions() async throws -> [SavedExpression] { storedExpressions }

    public func saveExpression(_ expression: SavedExpression) async throws {
        storedExpressions.removeAll { $0.id == expression.id }
        storedExpressions.insert(expression, at: 0)
    }

    public func deleteExpression(id: UUID) async throws {
        storedExpressions.removeAll { $0.id == id }
    }
}

/// Speaks nothing; remembers what it was asked to say.
public actor SilentSpeechSynthesizer: SpeechSynthesisService {
    public private(set) var spoken: [(text: String, rate: SpeakingRate)] = []
    public var voiceAvailable: Bool

    public init(voiceAvailable: Bool = true) { self.voiceAvailable = voiceAvailable }

    public func speak(_ text: String, locale: Locale, rate: SpeakingRate) async { spoken.append((text, rate)) }
    public func stop() async {}
    public func hasVoice(for locale: Locale) async -> Bool { voiceAvailable }
}

/// Keeps reminders in memory instead of scheduling notifications.
public actor NoReminderScheduler: ReminderScheduler {
    public private(set) var scheduled: [PlannedReminder] = []
    public var allowPermission: Bool

    public init(allowPermission: Bool = true) { self.allowPermission = allowPermission }

    public func requestPermission() async -> Bool { allowPermission }
    public func replaceReminders(with reminders: [PlannedReminder]) async throws { scheduled = reminders }
}

/// My English entries kept in memory. Saving the same wording twice keeps one entry.
public actor InMemoryMyEnglishRepository: MyEnglishRepository {
    private var stored: [MyEnglishEntry]

    public init(entries: [MyEnglishEntry] = []) { stored = entries }

    @discardableResult
    public func saveEntry(_ entry: MyEnglishEntry) async throws -> MyEnglishEntry {
        if let existing = stored.first(where: { $0.id == entry.id || $0.matchKey == entry.matchKey }) {
            if existing.id == entry.id { stored.removeAll { $0.id == entry.id }; stored.append(entry); return entry }
            return existing
        }
        stored.append(entry)
        return entry
    }

    public func entries() async throws -> [MyEnglishEntry] {
        stored.sorted { $0.savedAt > $1.savedAt }
    }

    public func deleteEntry(id: UUID) async throws {
        stored.removeAll { $0.id == id }
    }
}

extension AppContext {
    /// A fixed clock, calendar and seed so previews always look the same.
    public static let preview = AppContext(
        now: { previewDate },
        calendar: Calendar(identifier: .gregorian),
        randomSeed: { 1 }
    )

    /// 11 December 2026, 09:00 UTC.
    public static let previewDate = Date(timeIntervalSince1970: 1_796_979_600)
}
