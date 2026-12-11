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
#endif
