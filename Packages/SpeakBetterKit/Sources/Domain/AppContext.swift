import Foundation

/// The clock, calendar and randomness. The app gets the system ones from
/// Infrastructure (`AppContext.system`); tests and previews pass fixed ones, so
/// results are repeatable.
public struct AppContext: Sendable {
    public var now: @Sendable () -> Date
    public var calendar: Calendar
    /// A fresh random seed for each generated scenario or task.
    public var randomSeed: @Sendable () -> UInt64

    public init(now: @escaping @Sendable () -> Date, calendar: Calendar, randomSeed: @escaping @Sendable () -> UInt64) {
        self.now = now
        self.calendar = calendar
        self.randomSeed = randomSeed
    }
}
