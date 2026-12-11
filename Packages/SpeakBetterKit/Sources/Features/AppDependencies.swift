import Foundation
import Domain

/// Everything the app needs from the outside world, grouped by area. The app target
/// fills it with the Apple adapters; previews and tests fill it with fakes.
///
/// Only `ViewModelFactory` reads the whole thing. Each view model is handed just the
/// groups it uses (interface segregation), so no screen depends on all of it.
public struct AppDependencies: Sendable {
    public var audio: AudioServices
    public var speech: SpeechServices
    public var storage: LearnerStorage
    /// The on-device model when available, with the built-in rules behind it.
    public var coaching: CoachingProviders
    public var reminders: any ReminderScheduler
    public var context: AppContext

    public init(
        audio: AudioServices,
        speech: SpeechServices,
        storage: LearnerStorage,
        coaching: CoachingProviders = .builtIn,
        reminders: any ReminderScheduler = NoReminderScheduler(),
        context: AppContext = .live
    ) {
        self.audio = audio
        self.speech = speech
        self.storage = storage
        self.coaching = coaching
        self.reminders = reminders
        self.context = context
    }

    /// Convenience for adapters that each cover a whole area (audio, speech, storage).
    public init(
        recorder: some MicrophonePermissionService & AudioRecordingService & AudioSessionEventSource,
        playback: any AudioPlaybackService,
        speech: some SpeechSetupService & SpeechTranscriptionService,
        repository: some ProfileRepository & PracticeSessionRepository,
        stores: ProgressStores = .inMemory(),
        coaching: CoachingProviders = .builtIn,
        context: AppContext = .live
    ) {
        self.init(
            audio: AudioServices(microphonePermission: recorder, recorder: recorder, events: recorder, playback: playback),
            speech: SpeechServices(setup: speech, transcription: speech),
            storage: LearnerStorage(profiles: repository, sessions: repository, progress: stores),
            coaching: coaching,
            context: context
        )
    }

    /// The microphone, recorder and speaker, for screens that record and play back.
    public var recording: RecordingServices { RecordingServices(audio: audio, speech: speech) }
}

/// The microphone, recording, playback and read-aloud voice.
public struct AudioServices: Sendable {
    public var microphonePermission: any MicrophonePermissionService
    public var recorder: any AudioRecordingService
    /// Interruptions and route changes while recording.
    public var events: any AudioSessionEventSource
    public var playback: any AudioPlaybackService
    public var synthesis: any SpeechSynthesisService

    public init(
        microphonePermission: any MicrophonePermissionService,
        recorder: any AudioRecordingService,
        events: any AudioSessionEventSource,
        playback: any AudioPlaybackService,
        synthesis: any SpeechSynthesisService = SilentSpeechSynthesizer()
    ) {
        self.microphonePermission = microphonePermission
        self.recorder = recorder
        self.events = events
        self.playback = playback
        self.synthesis = synthesis
    }
}

/// On-device speech recognition: getting it ready, then transcribing.
public struct SpeechServices: Sendable {
    public var setup: any SpeechSetupService
    public var transcription: any SpeechTranscriptionService

    public init(setup: any SpeechSetupService, transcription: any SpeechTranscriptionService) {
        self.setup = setup
        self.transcription = transcription
    }
}

/// What a recording screen needs from the device: audio in and out, and transcription.
public struct RecordingServices: Sendable {
    public var audio: AudioServices
    public var speech: SpeechServices

    public init(audio: AudioServices, speech: SpeechServices) {
        self.audio = audio
        self.speech = speech
    }
}

/// Where the learner's profile, sessions, progress and saved English are kept.
public struct LearnerStorage: Sendable {
    public var profiles: any ProfileRepository
    public var sessions: any PracticeSessionRepository
    /// Results, LearnEnglish progress, writing and expressions.
    public var progress: ProgressStores
    /// Mistakes and expressions saved from feedback, shown in My English.
    public var myEnglish: any MyEnglishRepository
    /// Shown on Today when practice can't be kept, for example if local storage failed to open.
    public var warning: String?

    public init(
        profiles: any ProfileRepository,
        sessions: any PracticeSessionRepository,
        progress: ProgressStores = .inMemory(),
        myEnglish: any MyEnglishRepository = InMemoryMyEnglishRepository(),
        warning: String? = nil
    ) {
        self.profiles = profiles
        self.sessions = sessions
        self.progress = progress
        self.myEnglish = myEnglish
        self.warning = warning
    }
}

/// The clock, calendar and randomness. Fixed in tests so results are repeatable.
public struct AppContext: Sendable {
    public var now: @Sendable () -> Date
    public var calendar: Calendar
    /// A fresh random seed for each generated scenario or task.
    public var randomSeed: @Sendable () -> UInt64

    public init(
        now: @escaping @Sendable () -> Date = { Date.now },
        calendar: Calendar = .current,
        randomSeed: @escaping @Sendable () -> UInt64 = { UInt64.random(in: 1...UInt64.max) }
    ) {
        self.now = now
        self.calendar = calendar
        self.randomSeed = randomSeed
    }

    public static var live: AppContext { AppContext() }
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
    public static func preview(transcriptText: String = Strings.AppDependencies.morningYesIWentTo) -> AppDependencies {
        AppDependencies(
            recorder: FakeAudioRecorder(),
            playback: FakePlayback(),
            speech: FakeSpeechRecognizer(result: .success(transcriptText)),
            repository: InMemoryLearningRepository()
        )
    }
}
