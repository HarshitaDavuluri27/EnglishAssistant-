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
    @MainActor
    private static func makeDependencies() -> AppDependencies {
        // UI tests and screenshots can launch with fakes: -SpeakBetterDemo YES
        if UserDefaultsLaunchSettings().isDemoMode {
            return .preview(context: .system)
        }
        let context = AppContext.system
        let session = SystemAudioSession()
        let store = AudioFileStore.makeWithFallback()

        let storage: LearnerStorage
        do {
            let container = try PersistenceController.makeContainer()
            let repository = SwiftDataLearningRepository(container: container, audioFiles: store, now: context.now)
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
                recorder: AVAudioRecordingService(store: store, session: session),
                events: AVAudioSessionEventSource(),
                playback: AVAudioPlaybackService(store: store, session: session),
                synthesis: AVSpeechSynthesisService(session: session)
            ),
            speech: SpeechServices(setup: speech, transcription: speech),
            storage: storage,
            coaching: appleIntelligenceCoaching(),
            reminders: LocalReminderScheduler(),
            settingsLinks: UIKitSettingsLinks(),
            context: context
        )
    }

    /// Apple's on-device model first; the built-in rules when it isn't available.
    private static func appleIntelligenceCoaching() -> CoachingProviders {
        var coaching = CoachingProviders.builtIn
        coaching.status = FoundationModelsStatusService()
        coaching.scenarios.primary = FoundationModelsScenarioGenerator()
        coaching.conversation.primary = FoundationModelsConversationCoach()
        coaching.answers.primary = FoundationModelsAnswerChecker()
        coaching.writing.primary = FoundationModelsWritingCoach()
        coaching.writingTasks.primary = FoundationModelsWritingTaskGenerator()
        coaching.followUps.primary = FoundationModelsFollowUpProvider()
        coaching.challenges.primary = FoundationModelsChallengeGenerator()
        return coaching
    }
}
