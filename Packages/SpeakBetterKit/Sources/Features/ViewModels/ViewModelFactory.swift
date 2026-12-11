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
            storageWarning: dependencies.storageWarning
        )
    }

    public func makePractice() -> PracticeViewModel { PracticeViewModel() }
    public func makeLearn() -> LearnViewModel { LearnViewModel() }
    public func makeMyEnglish() -> MyEnglishViewModel { MyEnglishViewModel() }
    public func makeProgress() -> ProgressViewModel { ProgressViewModel(sessions: dependencies.sessions) }

    public func makePracticeSession(for scenario: Scenario) -> PracticeSessionViewModel {
        PracticeSessionViewModel(scenario: scenario, dependencies: dependencies)
    }
}
