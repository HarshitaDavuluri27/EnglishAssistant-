import Foundation
import Domain

/// Builds every view model from one set of dependencies. Views ask the factory
/// for a view model; they never create services themselves.
@MainActor
public struct ViewModelFactory {
    public let dependencies: AppDependencies

    public init(dependencies: AppDependencies) {
        self.dependencies = dependencies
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
    public func makeLearn() -> LearnViewModel { LearnViewModel() }
    public func makeMyEnglish() -> MyEnglishViewModel { MyEnglishViewModel() }
    public func makeProgress() -> ProgressViewModel { ProgressViewModel(sessions: dependencies.sessions) }

    public func makeMyEnglishLibrary() -> MyEnglishLibraryViewModel {
        MyEnglishLibraryViewModel(repository: dependencies.myEnglish)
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
}
