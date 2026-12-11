#if os(iOS)
import AVFoundation
import Domain

/// Plays back the learner's own recordings.
public actor AVAudioPlaybackService: AudioPlaybackService {
    private let store: AudioFileStore
    private let session: any AudioSessionControlling
    private var player: AVAudioPlayer?

    public init(store: AudioFileStore, session: any AudioSessionControlling) {
        self.store = store
        self.session = session
    }

    public func play(_ audio: RecordedAudio) async throws {
        player?.stop()
        try session.activateForSpokenAudio()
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
