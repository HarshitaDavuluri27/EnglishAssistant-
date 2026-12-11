import Foundation

/// A catalogue entry a test file is built around. A missing one is a broken test
/// setup, so this stops with a clear message instead of a bare force unwrap.
func fixture<T>(_ value: T?, _ name: String) -> T {
    guard let value else { fatalError("Missing test fixture: \(name)") }
    return value
}
