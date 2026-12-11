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
    /// The on-device model when available, with the built-in rules behind it.
    public var coaching: CoachingProviders
    /// Results, LearnEnglish progress and writing.
    public var stores: ProgressStores
    public var synthesis: any SpeechSynthesisService
    public var reminders: any ReminderScheduler
    /// A fresh random seed for each generated scenario or task. Fixed in tests.
    public var randomSeed: @Sendable () -> UInt64
    /// Mistakes and expressions saved from feedback, shown in My English.
    public var myEnglish: any MyEnglishRepository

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
        storageWarning: String? = nil,
        coaching: CoachingProviders = .builtIn,
        stores: ProgressStores = .inMemory(),
        synthesis: any SpeechSynthesisService = SilentSpeechSynthesizer(),
        reminders: any ReminderScheduler = NoReminderScheduler(),
        randomSeed: @escaping @Sendable () -> UInt64 = { UInt64.random(in: 1...UInt64.max) },
        myEnglish: any MyEnglishRepository = InMemoryMyEnglishRepository()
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
        self.coaching = coaching
        self.stores = stores
        self.synthesis = synthesis
        self.reminders = reminders
        self.randomSeed = randomSeed
        self.myEnglish = myEnglish
    }

    /// Convenience for adapters that each cover a whole area (audio, speech, storage).
    public init(
        recorder: some MicrophonePermissionService & AudioRecordingService & AudioSessionEventSource,
        playback: any AudioPlaybackService,
        speech: some SpeechSetupService & SpeechTranscriptionService,
        repository: some ProfileRepository & PracticeSessionRepository,
        now: @escaping @Sendable () -> Date = { Date() },
        calendar: Calendar = .current,
        storageWarning: String? = nil,
        coaching: CoachingProviders = .builtIn,
        stores: ProgressStores = .inMemory()
    ) {
        self.init(
            microphonePermission: recorder, recorder: recorder, audioEvents: recorder,
            playback: playback,
            speechSetup: speech, transcription: speech,
            profiles: repository, sessions: repository,
            now: now, calendar: calendar, storageWarning: storageWarning,
            coaching: coaching, stores: stores
        )
    }
}

/// The coaching providers, each with the built-in rules as a fallback. Adding the
/// on-device model means filling in `primary`; nothing else changes (open/closed).
public struct CoachingProviders: Sendable {
    public var status: any LanguageModelStatusService
    public var scenarios: Preferred<any ScenarioGenerator>
    public var conversation: Preferred<any ConversationCoach>
    public var answers: Preferred<any AnswerChecker>
    public var writing: Preferred<any WritingCoach>
    public var writingTasks: Preferred<any WritingTaskGenerator>
    public var followUps: Preferred<any FollowUpQuestionProvider>
    /// Fresh C1 to C2 challenges for the Learn tab.
    public var challenges: Preferred<any ChallengeGenerator>

    public init(status: any LanguageModelStatusService,
                scenarios: Preferred<any ScenarioGenerator>,
                conversation: Preferred<any ConversationCoach>,
                answers: Preferred<any AnswerChecker>,
                writing: Preferred<any WritingCoach>,
                writingTasks: Preferred<any WritingTaskGenerator>,
                followUps: Preferred<any FollowUpQuestionProvider>,
                challenges: Preferred<any ChallengeGenerator> = Preferred(primary: nil, fallback: OfflineChallengeGenerator())) {
        self.status = status
        self.scenarios = scenarios
        self.conversation = conversation
        self.answers = answers
        self.writing = writing
        self.writingTasks = writingTasks
        self.followUps = followUps
        self.challenges = challenges
    }

    /// Built-in rules only: works on every iPhone, in tests and in previews.
    public static let builtIn = CoachingProviders(
        status: FixedLanguageModelStatus(.unavailable),
        scenarios: Preferred(primary: nil, fallback: OfflineScenarioGenerator()),
        conversation: Preferred(primary: nil, fallback: RuleBasedConversationCoach()),
        answers: Preferred(primary: nil, fallback: RuleBasedAnswerChecker()),
        writing: Preferred(primary: nil, fallback: RuleBasedWritingCoach()),
        writingTasks: Preferred(primary: nil, fallback: CatalogueWritingTaskGenerator()),
        followUps: Preferred(primary: nil, fallback: CatalogueFollowUpProvider()))

    /// The on-device model first, built-in rules behind it.
    public static func preferring(
        status: any LanguageModelStatusService,
        scenarios: any ScenarioGenerator,
        conversation: any ConversationCoach,
        answers: any AnswerChecker,
        writing: any WritingCoach,
        writingTasks: any WritingTaskGenerator,
        followUps: any FollowUpQuestionProvider,
        challenges: (any ChallengeGenerator)? = nil
    ) -> CoachingProviders {
        let builtIn = CoachingProviders.builtIn
        return CoachingProviders(
            status: status,
            scenarios: Preferred(primary: scenarios, fallback: builtIn.scenarios.fallback),
            conversation: Preferred(primary: conversation, fallback: builtIn.conversation.fallback),
            answers: Preferred(primary: answers, fallback: builtIn.answers.fallback),
            writing: Preferred(primary: writing, fallback: builtIn.writing.fallback),
            writingTasks: Preferred(primary: writingTasks, fallback: builtIn.writingTasks.fallback),
            followUps: Preferred(primary: followUps, fallback: builtIn.followUps.fallback),
            challenges: Preferred(primary: challenges, fallback: builtIn.challenges.fallback))
    }
}

/// Where results, lesson progress, writing and My English expressions are kept.
public struct ProgressStores: Sendable {
    public var results: any PracticeResultRepository
    public var lessons: any LessonProgressRepository
    public var writing: any WritingRepository
    public var expressions: any ExpressionRepository

    public init(results: any PracticeResultRepository, lessons: any LessonProgressRepository, writing: any WritingRepository,
                expressions: any ExpressionRepository = InMemoryProgressStore()) {
        self.results = results
        self.lessons = lessons
        self.writing = writing
        self.expressions = expressions
    }

    /// One adapter that stores everything.
    public init(_ store: some PracticeResultRepository & LessonProgressRepository & WritingRepository & ExpressionRepository) {
        self.init(results: store, lessons: store, writing: store, expressions: store)
    }

    public static func inMemory() -> ProgressStores { ProgressStores(InMemoryProgressStore()) }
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
