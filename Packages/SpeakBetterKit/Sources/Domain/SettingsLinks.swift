import Foundation

/// Links into the Settings app, for when the learner has to change a permission.
public protocol SettingsLinks: Sendable {
    /// SpeakBetter's page (microphone and speech recognition).
    var appSettings: URL? { get }
    /// SpeakBetter's notification settings.
    var notificationSettings: URL? { get }
}

/// For tests, previews and platforms without a Settings app.
public struct NoSettingsLinks: SettingsLinks {
    public init() {}
    public var appSettings: URL? { nil }
    public var notificationSettings: URL? { nil }
}
