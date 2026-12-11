import Foundation

/// Where screen text is looked up by key. `BundleTextSource` reads this module's
/// Localizable.strings.
protocol LocalizedTextSource: Sendable {
    func text(forKey key: String) -> String
}
