import Foundation
@testable import Domain
@testable import Features

// Test shorthands: build a view model from one set of fakes. The app never does
// this; it goes through ViewModelFactory, which hands each view model only the
// dependency groups it needs.

extension PracticeSessionViewModel {
    convenience init(scenario: Scenario, dependencies deps: AppDependencies) {
        self.init(scenario: scenario, recording: deps.recording, storage: deps.storage,
                  coaching: deps.coaching, context: deps.context)
    }
}

extension ShadowingViewModel {
    convenience init(original: SessionReport, scenario: Scenario, feedback: ConversationFeedback? = nil,
                     dependencies deps: AppDependencies) {
        self.init(original: original, scenario: scenario, feedback: feedback, recording: deps.recording,
                  storage: deps.storage, coaching: deps.coaching, context: deps.context)
    }
}

extension LessonDetailViewModel {
    convenience init(lesson: ExternalLesson, dependencies deps: AppDependencies) {
        self.init(lesson: lesson, storage: deps.storage, coaching: deps.coaching, context: deps.context)
    }
}

extension ChallengeViewModel {
    convenience init(kind: ChallengeKind?, dependencies deps: AppDependencies) {
        self.init(kind: kind, storage: deps.storage, coaching: deps.coaching, context: deps.context)
    }
}

/// Storage backed by one in-memory repository, as most view model tests need.
func testStorage(_ repository: some ProfileRepository & PracticeSessionRepository = InMemoryLearningRepository(),
                 progress: ProgressStores = .inMemory(), warning: String? = nil) -> LearnerStorage {
    LearnerStorage(profiles: repository, sessions: repository, progress: progress, warning: warning)
}

func fixedContext(now: Date, calendar: Calendar = .current, seed: UInt64 = 1) -> AppContext {
    AppContext(now: { now }, calendar: calendar, randomSeed: { seed })
}

extension AppDependencies {
    /// The adapter-per-area shorthand on the fixed preview clock, for tests that don't care about time.
    init(
        recorder: some MicrophonePermissionService & AudioRecordingService & AudioSessionEventSource,
        playback: any AudioPlaybackService,
        speech: some SpeechSetupService & SpeechTranscriptionService,
        repository: some ProfileRepository & PracticeSessionRepository,
        stores: ProgressStores = .inMemory(),
        coaching: CoachingProviders = .builtIn
    ) {
        self.init(recorder: recorder, playback: playback, speech: speech, repository: repository,
                  stores: stores, coaching: coaching, context: .preview)
    }
}
