#if canImport(UserNotifications)
import Foundation
import UserNotifications
import Domain

extension LocalReminderScheduler: ReminderPermissionStatusProvider {
    public func reminderPermission() async -> ReminderPermission {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return Self.permission(for: settings.authorizationStatus)
    }

    /// Provisional and ephemeral authorisation still deliver notifications, so they count as allowed.
    static func permission(for status: UNAuthorizationStatus) -> ReminderPermission {
        // `.ephemeral` only exists on iOS, so it falls into `default` with the other allowed states.
        switch status {
        case .denied: .denied
        case .notDetermined: .notAsked
        default: .allowed
        }
    }
}
#endif
