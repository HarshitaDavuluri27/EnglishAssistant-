import SwiftUI
import Domain
import Features
import Infrastructure

@main
struct SpeakBetterApp: App {
    private let dependencies = SpeakBetterApp.makeDependencies()

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies)
        }
    }

    /// The composition root: the only place that picks concrete Apple adapters.
    private static func makeDependencies() -> AppDependencies {
        // UI tests and screenshots can launch with fakes: -SpeakBetterDemo YES
        if UserDefaults.standard.bool(forKey: "SpeakBetterDemo") {
            return .preview()
        }
        let store: AudioFileStore
        do {
            store = try AudioFileStore.makeDefault()
        } catch {
            store = AudioFileStore(directory: FileManager.default.temporaryDirectory)
        }

        let repository: any LearningRepository
        var storageWarning: String?
        do {
            let container = try PersistenceController.makeContainer()
            repository = SwiftDataLearningRepository(container: container, audioFiles: store)
        } catch {
            // Keep real recording and transcription working; only saving is affected.
            repository = InMemoryLearningRepository()
            storageWarning = "Your practice can't be saved on this iPhone right now, so it will be lost when you close the app. Restarting the iPhone or freeing up space may help."
        }

        return AppDependencies(
            recorder: AVAudioRecordingService(store: store),
            playback: AVAudioPlaybackService(store: store),
            speech: AppleSpeechRecognitionProvider(store: store),
            repository: repository,
            storageWarning: storageWarning
        )
    }
}
