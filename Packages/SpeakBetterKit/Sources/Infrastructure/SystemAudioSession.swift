#if os(iOS)
import AVFoundation

/// `AudioSessionControlling` backed by `AVAudioSession.sharedInstance()`.
public struct SystemAudioSession: AudioSessionControlling {
    public init() {}

    public func activateForRecording() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP, .allowBluetoothA2DP])
        try session.setActive(true)
    }

    public var isInputAvailable: Bool {
        AVAudioSession.sharedInstance().isInputAvailable
    }

    public func activateForSpokenAudio() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio)
        try session.setActive(true)
    }

    public func deactivate() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
#endif
