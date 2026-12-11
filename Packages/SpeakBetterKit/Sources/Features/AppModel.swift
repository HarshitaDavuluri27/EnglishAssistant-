import Foundation
import Observation
import Domain

/// State shared by the tabs: the learner's profile and recent sessions.
@MainActor
@Observable
public final class AppModel {
    public private(set) var profile: LearningProfile = .default
    public private(set) var recentSessions: [PracticeSession] = []
    public private(set) var loadError: String?

    public let dependencies: AppDependencies

    public init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    public func refresh() async {
        do {
            profile = try await dependencies.repository.loadProfile()
            recentSessions = try await dependencies.repository.recentSessions(limit: 50)
            loadError = nil
        } catch {
            loadError = "Your saved practice couldn't be loaded: \(error.localizedDescription)"
        }
    }

    public func delete(_ session: PracticeSession) async {
        do {
            try await dependencies.repository.deleteSession(id: session.id)
            recentSessions.removeAll { $0.id == session.id }
        } catch {
            loadError = "That attempt couldn't be deleted: \(error.localizedDescription)"
        }
    }

    public func updateDailyMinutes(_ minutes: Int) async {
        profile.dailyMinutes = minutes
        try? await dependencies.repository.saveProfile(profile)
    }

    public var todayPlan: [PlanItem] {
        DailyPlanBuilder.plan(availableMinutes: profile.dailyMinutes)
    }

    public var recommendedScenario: Scenario {
        ScenarioCatalogue.recommended(recentScenarioIDs: recentSessions.prefix(5).map(\.scenarioID))
    }

    public var sessionsToday: Int {
        let calendar = Calendar.current
        let now = dependencies.now()
        return recentSessions.filter { calendar.isDate($0.startedAt, inSameDayAs: now) }.count
    }
}
