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

        let profiles: any ProfileRepository
        let sessions: any PracticeSessionRepository
        let stores: ProgressStores
        let myEnglish: any MyEnglishRepository
        var storageWarning: String?
        do {
            let container = try PersistenceController.makeContainer()
            let repository = SwiftDataLearningRepository(container: container, audioFiles: store)
            profiles = repository
            sessions = repository
            stores = ProgressStores(repository)
            myEnglish = SwiftDataMyEnglishRepository(container: container)
        } catch {
            // Keep real recording and transcription working; only saving is affected.
            let repository = InMemoryLearningRepository()
            profiles = repository
            sessions = repository
            stores = .inMemory()
            myEnglish = InMemoryMyEnglishRepository()
            storageWarning = "Your practice can't be saved on this iPhone right now, so it will be lost when you close the app. Restarting the iPhone or freeing up space may help."
        }

        let speech = AppleSpeechRecognitionProvider(store: store)
        return AppDependencies(
            microphonePermission: AVMicrophonePermissionService(),
            recorder: AVAudioRecordingService(store: store),
            audioEvents: AVAudioSessionEventSource(),
            playback: AVAudioPlaybackService(store: store),
            speechSetup: speech,
            transcription: speech,
            profiles: profiles,
            sessions: sessions,
            storageWarning: storageWarning,
            // Apple's on-device model first; the built-in rules when it isn't available.
            coaching: .preferring(
                status: FoundationModelsStatusService(),
                scenarios: FoundationModelsScenarioGenerator(),
                conversation: FoundationModelsConversationCoach(),
                answers: FoundationModelsAnswerChecker(),
                writing: FoundationModelsWritingCoach(),
                writingTasks: FoundationModelsWritingTaskGenerator(),
                followUps: FoundationModelsFollowUpProvider(),
                challenges: FoundationModelsChallengeGenerator()
            ),
            stores: stores,
            synthesis: AVSpeechSynthesisService(),
            reminders: LocalReminderScheduler(),
            myEnglish: myEnglish
        )
    }
}
