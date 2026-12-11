import Foundation
import Observation
import Domain

@MainActor
@Observable
public final class TodayViewModel {
    public struct PlanRow: Equatable, Sendable, Identifiable {
        public var title: String
        public var minutesText: String
        public var id: String { title }
    }

    public struct ProgressBadge: Equatable, Sendable {
        public var text: String
        public var symbolName: String
        public var isPositive: Bool
    }

    public private(set) var planRows: [PlanRow] = []
    public private(set) var planSummary = ""
    public private(set) var recommendedScenario: Scenario
    public private(set) var badge = ProgressBadge(text: "Nothing practised yet today", symbolName: "circle.dashed", isPositive: false)
    public private(set) var errorMessage: String?
    public let storageWarning: String?

    private let profiles: any ProfileRepository
    private let sessions: any PracticeSessionRepository
    private let results: (any PracticeResultRepository)?
    private var history: [PracticeResult] = []
    private let scenarios: [Scenario]
    private let now: @Sendable () -> Date
    private let calendar: Calendar
    private var profile = LearningProfile.default

    public init(
        profiles: any ProfileRepository,
        sessions: any PracticeSessionRepository,
        scenarios: [Scenario] = ScenarioCatalogue.all,
        now: @escaping @Sendable () -> Date,
        calendar: Calendar,
        storageWarning: String? = nil,
        results: (any PracticeResultRepository)? = nil
    ) {
        self.profiles = profiles
        self.sessions = sessions
        self.results = results
        self.scenarios = scenarios
        self.now = now
        self.calendar = calendar
        self.storageWarning = storageWarning
        self.recommendedScenario = scenarios.first ?? ScenarioCatalogue.all[0]
        applyPlan()
    }

    public func load() async {
        do {
            profile = try await profiles.loadProfile()
            let recent = try await sessions.recentSessions(limit: 50)
            history = try await results?.results(limit: 200) ?? []
            let recentIDs = recent.prefix(5).map(\.scenarioID)
            // Recommend something suited to the speaking level: no C2 debate at B1.
            let level = profile.level(for: .speaking)
            let suitable = scenarios.filter { ($0.level ?? .b1) <= (level.next ?? level) }
            recommendedScenario = suitable.first { !recentIDs.contains($0.id) } ?? suitable.first ?? scenarios.first ?? recommendedScenario
            let today = recent.filter { calendar.isDate($0.startedAt, inSameDayAs: now()) }.count
            badge = today > 0
                ? ProgressBadge(text: "\(today) practised today", symbolName: "checkmark.circle", isPositive: true)
                : ProgressBadge(text: "Nothing practised yet today", symbolName: "circle.dashed", isPositive: false)
            errorMessage = nil
        } catch {
            errorMessage = "Your saved practice couldn't be loaded: \(error.localizedDescription)"
        }
        applyPlan()
    }

    public func setDailyMinutes(_ minutes: Int) async {
        profile.dailyMinutes = minutes
        applyPlan()
        do {
            try await profiles.saveProfile(profile)
        } catch {
            errorMessage = "Your daily time couldn't be saved: \(error.localizedDescription)"
        }
    }

    private func applyPlan() {
        let focus = FocusSkillChooser.focusSkill(profile: profile, results: history)
        let plan = DailyPlanBuilder.plan(availableMinutes: profile.dailyMinutes, focus: focus)
        planRows = plan.map { PlanRow(title: $0.activity.title, minutesText: "\($0.minutes) min") }
        planSummary = "\(DailyPlanBuilder.totalMinutes(plan)) minutes"
    }
}
