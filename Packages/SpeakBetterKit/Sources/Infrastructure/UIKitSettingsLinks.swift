#if os(iOS)
import UIKit
import Domain

/// The Settings app's pages for SpeakBetter, from UIKit.
public struct UIKitSettingsLinks: SettingsLinks {
    public let appSettings: URL?
    public let notificationSettings: URL?

    @MainActor
    public init() {
        appSettings = URL(string: UIApplication.openSettingsURLString)
        notificationSettings = URL(string: UIApplication.openNotificationSettingsURLString)
    }
}
#endif
