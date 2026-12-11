import Foundation

/// How the app was asked to start.
public protocol LaunchSettings: Sendable {
    /// Start with fakes instead of the microphone and storage, for UI tests and screenshots.
    var isDemoMode: Bool { get }
}
