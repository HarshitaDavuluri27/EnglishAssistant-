import Foundation

/// Whether SpeakBetter may show notifications. Read without prompting, so the
/// settings screen can explain what will happen before the system asks.
public enum ReminderPermission: Equatable, Sendable {
    /// Not asked yet. Turning reminders on shows the system prompt.
    case notAsked
    case allowed
    /// Refused or turned off in Settings. Only the learner can change it, in Settings.
    case denied
}

/// Reports the notification permission without asking for it. Kept apart from
/// `ReminderScheduler` so adapters that can't tell (fakes, previews) needn't pretend.
public protocol ReminderPermissionStatusProvider: Sendable {
    func reminderPermission() async -> ReminderPermission
}
