import Foundation

/// Whether Apple's on-device language model can be used. Checked at runtime,
/// because it depends on the iPhone, the OS and the learner's settings.
public enum LanguageModelAvailability: Equatable, Sendable {
    case available
    /// This iPhone can't run Apple Intelligence.
    case deviceNotEligible
    /// Apple Intelligence is turned off in Settings.
    case notEnabled
    /// The model is still downloading or preparing.
    case notReady
    case unavailable

    public var isAvailable: Bool { self == .available }
}

public protocol LanguageModelStatusService: Sendable {
    func availability() async -> LanguageModelAvailability
}

/// Thrown by on-device model adapters. Callers fall back to the built-in rules.
public enum LanguageModelError: Error, Equatable, Sendable {
    case unavailable(LanguageModelAvailability)
    /// The model's safety rules declined the request.
    case declined
    /// The answer was too long for the model's context.
    case tooLong
    /// The model's answer didn't pass validation (for example a quote that isn't in the transcript).
    case invalidResponse
    case failed(String)
}

/// A provider that is tried first, with another to use when it fails. The open/closed
/// way to add the on-device model: the built-in rules are never edited to add it.
public struct Preferred<Provider: Sendable>: Sendable {
    public var primary: Provider?
    public var fallback: Provider

    public init(primary: Provider?, fallback: Provider) {
        self.primary = primary
        self.fallback = fallback
    }

    /// Runs `body` with the primary provider, and with the fallback if there is no
    /// primary or it throws. Errors from the fallback are passed on.
    public func run<Output: Sendable>(_ body: @Sendable (Provider) async throws -> Output) async throws -> Output {
        if let primary {
            do {
                return try await body(primary)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                // Fall through to the built-in provider.
            }
        }
        return try await body(fallback)
    }
}

/// A small deterministic random generator, so generated content can be tested
/// with a fixed seed and still feel random in the app.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    // SplitMix64.
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Quotes from the learner's own words must really be there. Used to reject
/// anything a model made up.
public enum QuoteMatcher {
    public static func normalised(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "'")).inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// True when `quote` appears in `text`, ignoring case and punctuation.
    public static func text(_ text: String, contains quote: String) -> Bool {
        let q = normalised(quote)
        guard !q.isEmpty else { return false }
        return (" " + normalised(text) + " ").contains(" " + q + " ")
    }
}
