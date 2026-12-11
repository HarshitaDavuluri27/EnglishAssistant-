#if canImport(UserNotifications)
import Foundation
import Testing
import UserNotifications
@testable import Domain
@testable import Infrastructure

@Suite("Reminders: notification permission mapping")
struct ReminderPermissionTests {
    @Test func mapsSystemStatus() {
        #expect(LocalReminderScheduler.permission(for: .notDetermined) == .notAsked)
        #expect(LocalReminderScheduler.permission(for: .denied) == .denied)
        #expect(LocalReminderScheduler.permission(for: .authorized) == .allowed)
        #expect(LocalReminderScheduler.permission(for: .provisional) == .allowed)
    }
}
#endif
