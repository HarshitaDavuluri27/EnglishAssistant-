import Foundation
import Domain

/// Launch settings read from UserDefaults, which also holds launch arguments
/// such as `-SpeakBetterDemo YES`.
public struct UserDefaultsLaunchSettings: LaunchSettings {
    public init() {}

    public var isDemoMode: Bool {
        UserDefaults.standard.bool(forKey: AppConstants.demoModeKey)
    }
}
