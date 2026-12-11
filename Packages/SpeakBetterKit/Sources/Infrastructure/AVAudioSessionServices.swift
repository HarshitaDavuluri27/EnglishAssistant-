#if os(iOS)
import AVFoundation
import Domain

/// Microphone permission through AVAudioApplication.
public struct AVMicrophonePermissionService: MicrophonePermissionService {
    public init() {}

    public func microphonePermission() async -> MicrophonePermission {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: return .granted
        case .denied: return .denied
        case .undetermined: return .undetermined
        @unknown default: return .undetermined
        }
    }

    public func requestMicrophonePermission() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }
}

/// Interruptions, route changes and media resets from AVAudioSession.
public struct AVAudioSessionEventSource: AudioSessionEventSource {
    public init() {}

    public func events() -> AsyncStream<AudioSessionEvent> {
        AsyncStream { continuation in
            let center = NotificationCenter.default
            let tokens: [NSObjectProtocol] = [
                center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { note in
                    guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                          let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
                    continuation.yield(type == .began ? .interruptionBegan : .interruptionEnded)
                },
                center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: nil) { note in
                    guard let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                          let reason = AVAudioSession.RouteChangeReason(rawValue: raw) else { return }
                    if reason == .oldDeviceUnavailable { continuation.yield(.inputRouteLost) }
                },
                center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: nil) { _ in
                    continuation.yield(.mediaServicesReset)
                },
            ]
            continuation.onTermination = { _ in
                tokens.forEach { center.removeObserver($0) }
            }
        }
    }
}
#endif
