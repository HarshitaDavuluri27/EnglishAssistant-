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
        do {
            let store = try AudioFileStore.makeDefault()
            let container = try PersistenceController.makeContainer()
            return AppDependencies(
                recorder: AVAudioRecordingService(store: store),
                playback: AVAudioPlaybackService(store: store),
                speech: AppleSpeechRecognitionProvider(store: store),
                repository: SwiftDataLearningRepository(container: container, audioFiles: store)
            )
        } catch {
            // If local storage can't be opened, keep the app usable rather than crashing.
            assertionFailure("Storage unavailable: \(error)")
            return .preview()
        }
    }
}
