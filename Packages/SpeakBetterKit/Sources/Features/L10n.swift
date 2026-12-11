import Foundation

/// Reads text from this module's Localizable.strings. `{0}`, `{1}`… in a value are
/// replaced with the arguments in order, so a translation can move them around.
enum L10n {
    static func text(_ key: String) -> String {
        Bundle.module.localizedString(forKey: key, value: nil, table: nil)
    }

    static func text(_ key: String, _ arguments: Any...) -> String {
        var result = text(key)
        for (index, argument) in arguments.enumerated() {
            result = result.replacing("{\(index)}", with: String(describing: argument))
        }
        return result
    }
}
