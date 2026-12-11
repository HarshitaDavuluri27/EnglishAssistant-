import Foundation
import Domain

/// Re-plans the next week of reminders from the learner's settings and their
/// last practice, and hands them to the scheduler. Runs when the app opens or
/// comes back to the front, after every saved or deleted session, and whenever
/// reminder settings change. Safe to call often: each run replaces the last.
public struct ReminderRefresher: Sendable {
    private let profiles: any ProfileRepository
    private let sessions: any PracticeSessionRepository
    private let scheduler: any ReminderScheduler
    private let planner: ReminderPlanner
    private let now: @Sendable () -> Date
    private let calendar: Calendar

    public init(
        profiles: any ProfileRepository,
        sessions: any PracticeSessionRepository,
        scheduler: any ReminderScheduler,
        planner: ReminderPlanner = ReminderPlanner(),
        now: @escaping @Sendable () -> Date,
        calendar: Calendar
    ) {
        self.profiles = profiles
        self.sessions = sessions
        self.scheduler = scheduler
        self.planner = planner
        self.now = now
        self.calendar = calendar
    }

    /// The reminders that would be scheduled right now, soonest first.
    public func upcoming() async throws -> [PlannedReminder] {
        let profile = try await profiles.loadProfile()
        let lastPractice = try await sessions.recentSessions(limit: 1).first?.startedAt
        return planner.plan(settings: profile.reminders, lastPractice: lastPractice, now: now(),
                            dailyMinutes: profile.dailyMinutes, calendar: calendar)
    }

    /// Replaces the scheduled reminders. Returns false if anything failed; the
    /// previous reminders then stay as they were, and the next refresh tries again.
    @discardableResult
    public func refresh() async -> Bool {
        do {
            try await scheduler.replaceReminders(with: upcoming())
            return true
        } catch {
            return false
        }
    }
}

/// Wraps the session store so every saved or deleted session re-plans reminders:
/// practising today cancels today's reminder and moves the missed-day nudge on.
/// A decorator, so the practice screens don't need to know reminders exist.
public struct RemindingSessionRepository: PracticeSessionRepository {
    private let base: any PracticeSessionRepository
    private let refresher: ReminderRefresher

    public init(base: any PracticeSessionRepository, refresher: ReminderRefresher) {
        self.base = base
        self.refresher = refresher
    }

    public func save(_ session: PracticeSession) async throws {
        try await base.save(session)
        await refresher.refresh()
    }

    public func recentSessions(limit: Int) async throws -> [PracticeSession] {
        try await base.recentSessions(limit: limit)
    }

    public func deleteSession(id: UUID) async throws {
        try await base.deleteSession(id: id)
        await refresher.refresh()
    }
}

/// For schedulers that can't report permission. Says "not asked", so turning
/// reminders on goes through `requestPermission()` and takes its answer.
struct UnknownReminderPermission: ReminderPermissionStatusProvider {
    func reminderPermission() async -> ReminderPermission { .notAsked }
}

/// An in-memory scheduler with a permission state, for previews, demo mode and tests.
public actor FakeReminderNotifications: ReminderScheduler, ReminderPermissionStatusProvider {
    public private(set) var permission: ReminderPermission
    public var grantOnRequest: Bool
    public var failScheduling: Bool
    public private(set) var scheduled: [PlannedReminder] = []
    public private(set) var requestCount = 0
    public private(set) var replaceCount = 0

    public init(permission: ReminderPermission = .notAsked, grantOnRequest: Bool = true, failScheduling: Bool = false) {
        self.permission = permission
        self.grantOnRequest = grantOnRequest
        self.failScheduling = failScheduling
    }

    public func reminderPermission() async -> ReminderPermission { permission }

    public func requestPermission() async -> Bool {
        requestCount += 1
        // Like iOS: the prompt only appears once; after that the answer is fixed.
        if permission == .notAsked { permission = grantOnRequest ? .allowed : .denied }
        return permission == .allowed
    }

    public func replaceReminders(with reminders: [PlannedReminder]) async throws {
        replaceCount += 1
        if failScheduling { throw CocoaError(.featureUnsupported) }
        scheduled = reminders
    }

    /// Simulates the learner changing the switch in Settings.
    public func setPermission(_ permission: ReminderPermission) { self.permission = permission }
}
