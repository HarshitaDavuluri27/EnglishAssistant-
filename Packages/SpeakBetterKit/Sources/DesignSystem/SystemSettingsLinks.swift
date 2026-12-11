import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// Deep links into the Settings app. The only place outside Infrastructure that
/// needs UIKit, so feature screens stay free of platform checks. On macOS, where
/// the package's unit tests also run, there is no such link.
@MainActor
public enum SystemSettingsLinks {
    /// This app's page in Settings (microphone and speech permissions).
    public static var app: URL? {
        #if canImport(UIKit)
        URL(string: UIApplication.openSettingsURLString)
        #else
        nil
        #endif
    }

    /// This app's notification settings.
    public static var notifications: URL? {
        #if canImport(UIKit)
        URL(string: UIApplication.openNotificationSettingsURLString)
        #else
        nil
        #endif
    }
}
