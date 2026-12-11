import Foundation
import Domain

/// Everything a feature needs from the outside world, as domain protocols.
/// The app target builds the live set from Infrastructure; previews and tests use fakes.
public struct AppDependencies: Sendable {
    public var recorder: any AudioRecordingService
    public var playback: any AudioPlaybackService
    public var speech: any SpeechRecognitionProvider
    public var repository: any LearningRepository
    public var now: @Sendable () -> Date
    /// Shown on Today when practice can't be kept, for example if local storage failed to open.
    public var storageWarning: String?

    public init(
        recorder: any AudioRecordingService,
        playback: any AudioPlaybackService,
        speech: any SpeechRecognitionProvider,
        repository: any LearningRepository,
        now: @escaping @Sendable () -> Date = { Date() },
        storageWarning: String? = nil
    ) {
        self.storageWarning = storageWarning
        self.recorder = recorder
        self.playback = playback
        self.speech = speech
        self.repository = repository
        self.now = now
    }
}

extension AppDependencies {
    /// Fully in-memory dependencies with canned results, for previews and the simulator demo.
    public static func preview(transcriptText: String = "Morning! Yes, I went to the seaside with my sister. Erm, it was a bit windy but lovely. How about you?") -> AppDependencies {
        AppDependencies(
            recorder: FakeAudioRecorder(),
            playback: FakePlayback(),
            speech: FakeSpeechRecognizer(result: .success(transcriptText)),
            repository: InMemoryLearningRepository()
        )
    }
}
