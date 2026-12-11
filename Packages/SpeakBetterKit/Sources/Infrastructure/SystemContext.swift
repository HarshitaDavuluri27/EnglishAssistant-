import Foundation
import Domain

extension AppContext {
    /// The real clock, the device's calendar and a random seed. The only place the
    /// app reads the current time; everything else is handed `AppContext`.
    public static var system: AppContext {
        AppContext(now: { Date.now }, calendar: .current, randomSeed: { UInt64.random(in: 1...UInt64.max) })
    }
}
