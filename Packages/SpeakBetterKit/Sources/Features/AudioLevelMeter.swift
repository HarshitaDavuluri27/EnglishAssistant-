import Foundation
import Domain

/// Polls the recorder's input level while recording. One job: metering.
/// Keeps every sample for silence checks and reports a 0…1 value for the meter.
@MainActor
final class AudioLevelMeter {
    private(set) var samples: [Float] = []
    private var task: Task<Void, Never>?
    private let interval: Duration

    init(interval: Duration = .milliseconds(100)) {
        self.interval = interval
    }

    /// `onTick` receives the normalised level (nil when no reading) and the time since start.
    func start(
        recorder: some AudioRecordingService,
        now: @escaping @Sendable () -> Date,
        onTick: @escaping @MainActor (Double?, TimeInterval) -> Void
    ) {
        stop()
        samples = []
        let start = now()
        let interval = interval
        task = Task { [weak self] in
            while !Task.isCancelled {
                let level = await recorder.currentLevel()
                guard let self, !Task.isCancelled else { return }
                if let level { self.samples.append(level) }
                onTick(level.map(Self.normalised), now().timeIntervalSince(start))
                try? await Task.sleep(for: interval)
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    /// Maps dBFS (-60…0) to 0…1 for the meter.
    nonisolated static func normalised(_ decibels: Float) -> Double {
        let clamped = min(max(Double(decibels), -60), 0)
        return (clamped + 60) / 60
    }
}
