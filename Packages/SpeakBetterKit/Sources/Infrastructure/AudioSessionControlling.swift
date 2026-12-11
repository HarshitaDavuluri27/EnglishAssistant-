import Foundation

/// The parts of the shared audio session the recording, playback and read-aloud
/// adapters need. `SystemAudioSession` is the real one.
public protocol AudioSessionControlling: Sendable {
    /// Microphone and speaker together, for recording. Throws if the session can't start.
    func activateForRecording() throws
    /// Whether a microphone is connected right now.
    var isInputAvailable: Bool { get }
    /// Speaker only, tuned for speech, for playback and reading aloud.
    func activateForSpokenAudio() throws
    /// Lets other apps' audio resume.
    func deactivate()
}
