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
        if UserDefaults.standard.bool(forKey: AppConstants.demoModeKey) {
            return .preview()
        }
        let store: AudioFileStore
        do {
            store = try AudioFileStore.makeDefault()
        } catch {
            store = AudioFileStore(directory: FileManager.default.temporaryDirectory)
        }

        let storage: LearnerStorage
        do {
            let container = try PersistenceController.makeContainer()
            let repository = SwiftDataLearningRepository(container: container, audioFiles: store)
            storage = LearnerStorage(profiles: repository, sessions: repository, progress: ProgressStores(repository),
                                     myEnglish: SwiftDataMyEnglishRepository(container: container))
        } catch {
            // Keep real recording and transcription working; only saving is affected.
            let repository = InMemoryLearningRepository()
            storage = LearnerStorage(profiles: repository, sessions: repository, progress: .inMemory(),
                                     myEnglish: InMemoryMyEnglishRepository(), warning: Strings.Today.storageUnavailable)
        }

        let speech = AppleSpeechRecognitionProvider(store: store)
        return AppDependencies(
            audio: AudioServices(
                microphonePermission: AVMicrophonePermissionService(),
                recorder: AVAudioRecordingService(store: store),
                events: AVAudioSessionEventSource(),
                playback: AVAudioPlaybackService(store: store),
                synthesis: AVSpeechSynthesisService()
            ),
            speech: SpeechServices(setup: speech, transcription: speech),
            storage: storage,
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
            reminders: LocalReminderScheduler()
        )
    }
}
