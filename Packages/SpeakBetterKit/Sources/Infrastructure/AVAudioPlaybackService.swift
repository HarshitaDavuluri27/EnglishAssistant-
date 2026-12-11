#if os(iOS)
import AVFoundation
import Domain

/// Plays back the learner's own recordings.
public actor AVAudioPlaybackService: AudioPlaybackService {
    private let store: AudioFileStore
    private var player: AVAudioPlayer?

    public init(store: AudioFileStore) {
        self.store = store
    }

    public func play(_ audio: RecordedAudio) async throws {
        player?.stop()
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio)
        try session.setActive(true)
        let player = try AVAudioPlayer(contentsOf: store.url(for: audio.fileName))
        player.prepareToPlay()
        player.play()
        self.player = player
    }

    public func stop() async {
        player?.stop()
        player = nil
    }
}
#endif
