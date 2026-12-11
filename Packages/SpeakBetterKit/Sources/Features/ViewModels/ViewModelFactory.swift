import Foundation
import Domain

/// The one place view models are built. A screen asks for its view model when it
/// is shown; each view model receives only the dependency groups it uses.
@MainActor
public struct ViewModelFactory {
    public let dependencies: AppDependencies
    private let reminderRefresher: ReminderRefresher

    public init(dependencies: AppDependencies) {
        let refresher = ReminderRefresher(storage: dependencies.storage, scheduler: dependencies.reminders,
                                          context: dependencies.context)
        // Every saved or deleted session re-plans reminders, whichever screen saved it.
        var wired = dependencies
        wired.storage.sessions = RemindingSessionRepository(base: dependencies.storage.sessions, refresher: refresher)
        self.dependencies = wired
        self.reminderRefresher = refresher
    }

    private var storage: LearnerStorage { dependencies.storage }
    private var coaching: CoachingProviders { dependencies.coaching }
    private var context: AppContext { dependencies.context }

    public func makeToday() -> TodayViewModel {
        TodayViewModel(storage: storage, context: context)
    }

    public func makeLevels() -> LevelsViewModel {
        LevelsViewModel(storage: storage, context: context)
    }

    public func makeScenarioGenerator() -> ScenarioGeneratorViewModel {
        ScenarioGeneratorViewModel(profiles: storage.profiles, coaching: coaching, context: context)
    }

    public func makePractice() -> PracticeViewModel { PracticeViewModel() }

    public func makeLearn() -> LearnViewModel {
        LearnViewModel(storage: storage, status: coaching.status, context: context)
    }

    public func makeLessonDetail(_ lesson: ExternalLesson) -> LessonDetailViewModel {
        LessonDetailViewModel(lesson: lesson, storage: storage, coaching: coaching, context: context)
    }

    public func makeChallenge(kind: ChallengeKind?) -> ChallengeViewModel {
        ChallengeViewModel(kind: kind, storage: storage, coaching: coaching, context: context)
    }

    public func makeMyEnglish() -> MyEnglishViewModel { MyEnglishViewModel() }

    public func makeProgress() -> ProgressViewModel { ProgressViewModel(sessions: storage.sessions) }

    public func makeReminderSettings() -> ReminderSettingsViewModel {
        ReminderSettingsViewModel(
            profiles: storage.profiles,
            scheduler: dependencies.reminders,
            // The notification adapter can report permission; fakes that can't fall back to asking.
            permissionStatus: (dependencies.reminders as? any ReminderPermissionStatusProvider) ?? UnknownReminderPermission(),
            refresher: reminderRefresher,
            settingsLinks: dependencies.settingsLinks,
            context: context
        )
    }

    public func makeWritingHome() -> WritingHomeViewModel {
        WritingHomeViewModel(storage: storage, coaching: coaching, context: context)
    }

    public func makeWritingPractice(task: WritingTask, level: CEFRLevel) -> WritingPracticeViewModel {
        WritingPracticeViewModel(task: task, level: level, storage: storage, coaching: coaching, context: context)
    }

    public func makePracticeSession(for scenario: Scenario) -> PracticeSessionViewModel {
        PracticeSessionViewModel(scenario: scenario, recording: dependencies.recording, storage: storage,
                                 coaching: coaching, context: context)
    }

    /// "Improve and repeat" after a practice turn.
    public func makeShadowing(original: SessionReport, scenario: Scenario, feedback: ConversationFeedback? = nil) -> ShadowingViewModel {
        ShadowingViewModel(original: original, scenario: scenario, feedback: feedback, recording: dependencies.recording,
                           storage: storage, coaching: coaching, context: context)
    }

    /// My English with the learner's saved expressions.
    public func makeMyEnglishLibrary() -> MyEnglishLibraryViewModel {
        MyEnglishLibraryViewModel(repository: storage.myEnglish, expressions: storage.progress.expressions,
                                  synthesis: dependencies.audio.synthesis)
    }
}
