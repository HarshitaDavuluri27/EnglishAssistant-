import Foundation

/// `LocalizedTextSource` backed by a bundle's Localizable.strings.
struct BundleTextSource: LocalizedTextSource {
    let bundle: Bundle

    func text(forKey key: String) -> String {
        bundle.localizedString(forKey: key, value: nil, table: nil)
    }
}
