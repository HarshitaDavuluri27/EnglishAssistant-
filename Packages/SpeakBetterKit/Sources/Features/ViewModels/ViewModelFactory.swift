import Foundation
import Domain

/// Builds every view model from one set of dependencies. Views ask the factory
/// for a view model; they never create services themselves.
@MainActor
public struct ViewModelFactory {
    public let dependencies: AppDependencies
    private let reminderRefresher: ReminderRefresher

    public init(dependencies: AppDependencies) {
        let refresher = ReminderRefresher(
            profiles: dependencies.profiles,
            sessions: dependencies.sessions,
            scheduler: dependencies.reminders,
            now: dependencies.now,
            calendar: dependencies.calendar
        )
        // Every saved or deleted session re-plans reminders, whichever screen saved it.
        var wired = dependencies
        wired.sessions = RemindingSessionRepository(base: dependencies.sessions, refresher: refresher)
        self.dependencies = wired
        self.reminderRefresher = refresher
    }

    public func makeToday() -> TodayViewModel {
        TodayViewModel(
            profiles: dependencies.profiles,
            sessions: dependencies.sessions,
            now: dependencies.now,
            calendar: dependencies.calendar,
            storageWarning: dependencies.storageWarning,
            results: dependencies.stores.results
        )
    }

    public func makeLevels() -> LevelsViewModel {
        LevelsViewModel(profiles: dependencies.profiles, results: dependencies.stores.results,
                        now: dependencies.now, calendar: dependencies.calendar)
    }

    public func makeScenarioGenerator() -> ScenarioGeneratorViewModel {
        ScenarioGeneratorViewModel(profiles: dependencies.profiles, generators: dependencies.coaching.scenarios,
                                   status: dependencies.coaching.status, randomSeed: dependencies.randomSeed)
    }

    public func makePractice() -> PracticeViewModel { PracticeViewModel() }
    public func makeLearn() -> LearnViewModel {
        LearnViewModel(profiles: dependencies.profiles, lessons: dependencies.stores.lessons,
                       status: dependencies.coaching.status, calendar: dependencies.calendar)
    }

    public func makeLessonDetail(_ lesson: ExternalLesson) -> LessonDetailViewModel {
        LessonDetailViewModel(lesson: lesson, dependencies: dependencies)
    }

    public func makeChallenge(kind: ChallengeKind?) -> ChallengeViewModel {
        ChallengeViewModel(kind: kind, dependencies: dependencies)
    }
    public func makeMyEnglish() -> MyEnglishViewModel { MyEnglishViewModel() }
    public func makeProgress() -> ProgressViewModel { ProgressViewModel(sessions: dependencies.sessions) }

    public func makeReminderSettings() -> ReminderSettingsViewModel {
        ReminderSettingsViewModel(
            profiles: dependencies.profiles,
            scheduler: dependencies.reminders,
            // The notification adapter can report permission; fakes that can't fall back to asking.
            permissionStatus: (dependencies.reminders as? any ReminderPermissionStatusProvider) ?? UnknownReminderPermission(),
            refresher: reminderRefresher,
            now: dependencies.now,
            calendar: dependencies.calendar
        )
    }

    public func makeWritingHome() -> WritingHomeViewModel {
        WritingHomeViewModel(profiles: dependencies.profiles, writing: dependencies.stores.writing,
                             coaching: dependencies.coaching, randomSeed: dependencies.randomSeed)
    }

    public func makeWritingPractice(task: WritingTask, level: CEFRLevel) -> WritingPracticeViewModel {
        WritingPracticeViewModel(task: task, level: level, coaching: dependencies.coaching, writing: dependencies.stores.writing,
                                 results: dependencies.stores.results, myEnglish: dependencies.myEnglish, now: dependencies.now)
    }

    public func makePracticeSession(for scenario: Scenario) -> PracticeSessionViewModel {
        PracticeSessionViewModel(scenario: scenario, dependencies: dependencies)
    }

    /// "Improve and repeat" after a practice turn.
    public func makeShadowing(original: SessionReport, scenario: Scenario, feedback: ConversationFeedback? = nil) -> ShadowingViewModel {
        ShadowingViewModel(original: original, scenario: scenario, feedback: feedback, dependencies: dependencies)
    }

    /// My English with the learner's saved expressions.
    public func makeMyEnglishLibrary() -> MyEnglishLibraryViewModel {
        MyEnglishLibraryViewModel(repository: dependencies.myEnglish, expressions: dependencies.stores.expressions,
                                  synthesis: dependencies.synthesis)
    }
}
