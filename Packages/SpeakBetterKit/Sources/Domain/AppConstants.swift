import Foundation

/// Fixed identifiers and settings keys used across the app. Text the learner reads
/// is not here: that lives in the Features module's Localizable.strings.
public enum AppConstants {
    /// The English SpeakBetter teaches, reads aloud and transcribes.
    public static let britishEnglishIdentifier = "en-GB"
    public static let britishEnglish = Locale(identifier: britishEnglishIdentifier)
    /// Launch argument (`-SpeakBetterDemo YES`) that starts the app with fakes, for UI tests and screenshots.
    public static let demoModeKey = "SpeakBetterDemo"
    /// Name of the on-device SwiftData store.
    public static let storeName = "SpeakBetter"
}
