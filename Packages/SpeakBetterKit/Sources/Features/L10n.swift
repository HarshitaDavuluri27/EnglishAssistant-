import Foundation

/// Reads text by key. `{0}`, `{1}`… in a value are replaced with the arguments in
/// order, so a translation can move them around.
enum L10n {
    static let source: any LocalizedTextSource = BundleTextSource(bundle: .module)

    static func text(_ key: String) -> String {
        source.text(forKey: key)
    }

    static func text(_ key: String, _ arguments: Any...) -> String {
        var result = text(key)
        for (index, argument) in arguments.enumerated() {
            result = result.replacing("{\(index)}", with: String(describing: argument))
        }
        return result
    }
}
