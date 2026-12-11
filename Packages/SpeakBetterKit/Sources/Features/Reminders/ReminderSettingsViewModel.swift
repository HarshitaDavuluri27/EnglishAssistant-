import Foundation
import Observation
import Domain

/// The reminder settings screen: one switch for a daily reminder at a chosen
/// time, one for a friendly nudge after a missed day, and the notification
/// permission behind them. Every change is saved to the profile and the
/// reminders are re-planned straight away.
@MainActor
@Observable
public final class ReminderSettingsViewModel {
    public private(set) var isEnabled = false
    public private(set) var hour = ReminderSettings().hour
    public private(set) var minute = ReminderSettings().minute
    public private(set) var nudgeAfterMissedDay = ReminderSettings().nudgeAfterMissedDay
    public private(set) var permission: ReminderPermission = .notAsked
    /// The soonest reminder that's scheduled, or nil when none is.
    public private(set) var nextReminder: PlannedReminder?
    public private(set) var errorMessage: String?

    /// Where to send the learner to turn notifications on.
    public let notificationSettingsURL: URL?
    private let profiles: any ProfileRepository
    private let scheduler: any ReminderScheduler
    private let permissionStatus: any ReminderPermissionStatusProvider
    private let refresher: ReminderRefresher
    private let now: @Sendable () -> Date
    private let calendar: Calendar

    public init(
        profiles: any ProfileRepository,
        scheduler: any ReminderScheduler,
        permissionStatus: any ReminderPermissionStatusProvider,
        refresher: ReminderRefresher,
        settingsLinks: any SettingsLinks,
        context: AppContext
    ) {
        self.notificationSettingsURL = settingsLinks.notificationSettings
        self.profiles = profiles
        self.scheduler = scheduler
        self.permissionStatus = permissionStatus
        self.refresher = refresher
        self.now = context.now
        self.calendar = context.calendar
    }

    // MARK: - Actions

    public func load() async {
        permission = await permissionStatus.reminderPermission()
        do {
            apply(try await profiles.loadProfile().reminders)
            errorMessage = nil
        } catch {
            errorMessage = Strings.Reminders.yourReminderSettingsCouldntBe(error.localizedDescription)
        }
        await updateNextReminder()
    }

    /// Called when the app opens or comes back to the front, for example after
    /// the learner changed notifications in Settings or the day rolled over.
    public func appBecameActive() async {
        await refresher.refresh()
        await load()
    }

    /// Turning reminders on asks for notification permission first if needed.
    /// If permission is refused, reminders stay off and the screen explains why.
    public func setEnabled(_ enabled: Bool) async {
        if enabled && permission != .allowed {
            isEnabled = true
            let granted = await scheduler.requestPermission()
            let reported = await permissionStatus.reminderPermission()
            // A scheduler that can't report permission says "not asked"; trust the answer we just got.
            permission = granted ? .allowed : (reported == .notAsked ? .denied : reported)
            guard granted else {
                isEnabled = false
                return
            }
        }
        await update { $0.isEnabled = enabled }
    }

    public func setTime(hour: Int, minute: Int) async {
        await update {
            $0.hour = min(max(hour, 0), 23)
            $0.minute = min(max(minute, 0), 59)
        }
    }

    /// For a time picker: takes the hour and minute of any date.
    public func setTime(_ date: Date) async {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        await setTime(hour: parts.hour ?? hour, minute: parts.minute ?? minute)
    }

    public func setNudgeAfterMissedDay(_ on: Bool) async {
        await update { $0.nudgeAfterMissedDay = on }
    }

    // MARK: - What the screen shows

    /// Today at the chosen time, for a time picker.
    public var reminderTime: Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now()) ?? now()
    }

    public var reminderTimeText: String { timeText(reminderTime) }

    /// The time and nudge controls only matter once reminders are on.
    public var showsOptions: Bool { isEnabled }

    /// Explains the permission, or nil when there's nothing to say.
    public var permissionMessage: String? {
        switch permission {
        case .denied:
            Strings.Reminders.notificationsAreTurnedOffFor
        case .notAsked where !isEnabled:
            Strings.Reminders.whenYouTurnRemindersOn
        default:
            nil
        }
    }

    public var showsOpenSettings: Bool { permission == .denied }

    public var nextReminderText: String? {
        guard permission == .allowed, isEnabled else { return nil }
        guard let next = nextReminder else { return Strings.Reminders.youreAllSetTheresNothing }
        let when = Strings.Reminders.at(dayText(next.date), timeText(next.date))
        switch next.kind {
        case .daily: return Strings.Reminders.nextReminder(when)
        case .missedDay: return Strings.Reminders.nextAFriendlyNudge(when)
        }
    }

    public let dailyExplanation = Strings.Reminders.oneReminderADayAt
    public let nudgeExplanation = Strings.Reminders.ifYouMissADay

    // MARK: - Private

    private func update(_ change: (inout ReminderSettings) -> Void) async {
        do {
            // Read the profile fresh so other screens' changes aren't overwritten.
            var profile = try await profiles.loadProfile()
            change(&profile.reminders)
            apply(profile.reminders)
            try await profiles.saveProfile(profile)
            errorMessage = nil
        } catch {
            errorMessage = Strings.Reminders.yourReminderSettingsCouldntBe2(error.localizedDescription)
            return
        }
        if !(await refresher.refresh()) {
            errorMessage = Strings.Reminders.yourRemindersCouldntBeScheduled
        }
        await updateNextReminder()
    }

    private func apply(_ settings: ReminderSettings) {
        isEnabled = settings.isEnabled
        hour = settings.hour
        minute = settings.minute
        nudgeAfterMissedDay = settings.nudgeAfterMissedDay
    }

    private func updateNextReminder() async {
        nextReminder = (try? await refresher.upcoming())?.min { $0.date < $1.date }
    }

    private func timeText(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: calendar.locale ?? .current,
                                        calendar: calendar, timeZone: calendar.timeZone))
    }

    private func dayText(_ date: Date) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now()), to: calendar.startOfDay(for: date)).day
        if days == 0 { return Strings.Reminders.today }
        if days == 1 { return Strings.Reminders.tomorrow }
        let weekday = date.formatted(Date.FormatStyle(locale: calendar.locale ?? .current, calendar: calendar,
                                                      timeZone: calendar.timeZone).weekday(.wide))
        return Strings.Reminders.on(weekday)
    }
}
