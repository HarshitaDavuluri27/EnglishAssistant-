import Foundation
import Observation
import Domain

/// View model for one push-to-talk practice turn: permission, recording,
/// transcription and the report.
///
/// It coordinates; the work is done by injected collaborators:
/// `RecordingStateMachine` decides transitions, `AudioLevelMeter` meters,
/// `SessionAnalyzer` builds the report, and the domain services record,
/// transcribe and save. State lives on the main actor; audio and speech run
/// in their own actors.
@MainActor
@Observable
public final class PracticeSessionViewModel {
    public private(set) var phase: RecordingPhase = .idle
    public private(set) var speechAvailability: SpeechAvailability?
    public private(set) var isPreparingSpeech = false
    /// Latest input level from 0 (silent) to 1 (loud), for the level meter.
    public private(set) var inputLevel: Double = 0
    public private(set) var elapsed: TimeInterval = 0
    /// Set when the session could not be saved. The report is still shown.
    public private(set) var saveError: String?

    public let scenario: Scenario
    public private(set) var locale: Locale
    /// Coaching on the answer, shown under the report.
    public let coaching: SessionCoachingViewModel

    private let audio: AudioServices
    /// Where to send the learner to turn the microphone on.
    public let settingsURL: URL?
    private let speech: SpeechServices
    private let storage: LearnerStorage
    private let context: AppContext
    private let analyzer: SessionAnalyzer
    private let meter = AudioLevelMeter()
    private var eventsTask: Task<Void, Never>?
    /// Set synchronously when the finger lifts before recording has started,
    /// so a quick tap can't leave the microphone running.
    private var pendingStop = false
    /// A finished recording that hasn't been saved yet. Deleted if the attempt is abandoned.
    private var unsavedAudio: RecordedAudio?
    /// Changes on every new attempt so late results from a cancelled attempt are dropped.
    private var attempt = UUID()

    public init(
        scenario: Scenario,
        recording: RecordingServices,
        storage: LearnerStorage,
        coaching: CoachingProviders,
        context: AppContext,
        locale: Locale = AppConstants.britishEnglish,
        analyzer: SessionAnalyzer = SessionAnalyzer()
    ) {
        self.scenario = scenario
        self.audio = recording.audio
        self.settingsURL = recording.settingsLinks.appSettings
        self.speech = recording.speech
        self.storage = storage
        self.context = context
        self.locale = locale
        self.analyzer = analyzer
        self.coaching = SessionCoachingViewModel(storage: storage, coaching: coaching, context: context)
    }

    // MARK: Presentation

    public var statusText: String { phase.statusText }
    public var isRecording: Bool { phase.isRecording }
    public var showsCancel: Bool { phase.isActive }
    public var isRecordButtonBusy: Bool { phase.isActive && !phase.isRecording }
    public var showsActivityIndicator: Bool {
        switch phase {
        case .requestingPermission, .preparing, .stopping, .transcribing, .analysing: true
        default: false
        }
    }
    public var showsPermissionHelp: Bool { phase == .permissionDenied }
    public var showsRetry: Bool {
        if case .failed = phase { return true }
        return false
    }
    public var elapsedText: String { Formatters.duration(elapsed) }
    public var suggestedLengthText: String { Strings.PracticeSession.aimForAboutSeconds(scenario.suggestedSeconds) }

    public var report: SessionReportViewModel? {
        guard case .report(let report) = phase else { return nil }
        return SessionReportViewModel(report: report, saveError: saveError)
    }

    public var speechBanner: SpeechBanner? {
        guard let availability = speechAvailability, let message = availability.bannerMessage else { return nil }
        let action: SpeechBanner.Action? = switch availability {
        case .needsDownload, .permissionRequired: .prepare
        case .permissionDenied: .openSettings
        default: nil
        }
        return SpeechBanner(message: message, actionTitle: availability.actionTitle, action: action)
    }

    // MARK: Lifecycle

    /// Loads the learner's speech locale and checks speech readiness.
    public func onAppear() async {
        if let profile = try? await storage.profiles.loadProfile() {
            locale = profile.speechLocale
        }
        await refreshSpeechAvailability()
    }

    /// The screen went away (this also fires on tab switches): stop the microphone,
    /// but let an answer that is already being transcribed finish and save.
    public func onDisappear() async {
        await cancelIfRecording()
    }

    // MARK: Speech readiness

    public func refreshSpeechAvailability() async {
        speechAvailability = await speech.setup.availability(for: locale)
    }

    /// Asks for speech permission or downloads the British English model.
    public func prepareSpeech() async {
        isPreparingSpeech = true
        speechAvailability = await speech.setup.makeReady(for: locale)
        isPreparingSpeech = false
    }

    // MARK: Push to talk

    /// Finger down. Records the intent synchronously, then starts.
    public func pressBegan() {
        pendingStop = false
        Task { await beginRecording() }
    }

    /// Finger up (or the touch was cancelled). Records the intent synchronously, then stops.
    public func pressEnded() {
        if !phase.isRecording { pendingStop = true }
        Task { await endRecording() }
    }

    public func beginRecording() async {
        guard send(.startRequested) else { return }
        let thisAttempt = UUID()
        attempt = thisAttempt
        elapsed = 0
        saveError = nil
        await discardUnsavedAudio()

        var permission = await audio.microphonePermission.microphonePermission()
        if permission == .undetermined {
            permission = await audio.microphonePermission.requestMicrophonePermission() ? .granted : .denied
        }
        guard attempt == thisAttempt else { return }
        guard permission == .granted else {
            pendingStop = false
            send(.permissionDenied)
            return
        }
        send(.permissionGranted)

        do {
            try await audio.recorder.prepare()
            try await audio.recorder.start()
        } catch {
            guard attempt == thisAttempt else { return }
            pendingStop = false
            send(.prepareFailed(error as? RecordingFailure ?? .microphoneUnavailable))
            return
        }
        guard attempt == thisAttempt else {
            await audio.recorder.cancel()
            return
        }
        send(.prepared(at: context.now()))
        startMonitoring()

        // The learner let go before the microphone was ready: stop straight away.
        if pendingStop {
            pendingStop = false
            await endRecording()
        }
    }

    public func endRecording() async {
        await stop(interrupted: false)
    }

    /// One action for VoiceOver and Switch Control users, who cannot press and hold.
    public func toggleRecording() async {
        if phase.isRecording {
            await endRecording()
        } else if !phase.isActive {
            pendingStop = false
            await beginRecording()
        }
    }

    public func cancel() async {
        guard phase.isActive else { return }
        attempt = UUID()
        stopMonitoring()
        pendingStop = false
        send(.cancelRequested)
        await audio.recorder.cancel()
        await discardUnsavedAudio()
    }

    /// Cancels only while the microphone is in use.
    public func cancelIfRecording() async {
        switch phase {
        case .requestingPermission, .preparing, .recording: await cancel()
        default: break
        }
    }

    /// Back to the start after a report or failure.
    public func reset() {
        coaching.reset()
        send(.reset)
        inputLevel = 0
        elapsed = 0
        Task { await discardUnsavedAudio() }
    }

    public func playRecording() async {
        guard case .report(let report) = phase else { return }
        try? await audio.playback.play(report.audio)
    }

    // MARK: Private

    private func stop(interrupted: Bool) async {
        switch phase {
        case .requestingPermission, .preparing:
            pendingStop = true
            return
        case .recording:
            break
        default:
            return
        }
        let thisAttempt = attempt
        guard case .recording(let startedAt) = phase else { return }
        send(interrupted ? .interrupted : .stopRequested)
        let samples = meter.samples
        stopMonitoring()

        var audio: RecordedAudio
        do {
            audio = try await self.audio.recorder.stop()
        } catch {
            guard attempt == thisAttempt else { return }
            send(.recordingFailed(error as? RecordingFailure ?? .recordingFailed(error.localizedDescription)))
            return
        }
        guard attempt == thisAttempt else {
            await self.audio.recorder.discard(audio)
            return
        }
        unsavedAudio = audio
        audio.levelSamples = samples
        audio.wasInterrupted = interrupted
        guard send(.captured(audio)), case .transcribing = phase else {
            // Too short to keep.
            await discardUnsavedAudio()
            return
        }

        await transcribeAndSave(audio, startedAt: startedAt, attempt: thisAttempt)
    }

    private func startMonitoring() {
        meter.start(recorder: audio.recorder, now: context.now) { [weak self] level, elapsed in
            guard let self else { return }
            if let level { self.inputLevel = level }
            self.elapsed = elapsed
        }
        let events = audio.events.events()
        eventsTask = Task { [weak self] in
            for await event in events {
                guard let self else { return }
                await self.handle(event)
            }
        }
    }

    private func stopMonitoring() {
        meter.stop()
        eventsTask?.cancel()
        eventsTask = nil
        inputLevel = 0
    }

    private func handle(_ event: AudioSessionEvent) async {
        guard phase.isRecording else { return }
        switch event {
        case .interruptionBegan, .inputRouteLost:
            // Keep what was said so far. Run in a new task: stopping cancels this
            // event-listening task, and transcription must not inherit that cancellation.
            Task { await self.stop(interrupted: true) }
        case .mediaServicesReset:
            attempt = UUID()
            stopMonitoring()
            send(.recordingFailed(.audioServicesReset))
            await audio.recorder.cancel()
        case .interruptionEnded:
            break
        }
    }

    private func discardUnsavedAudio() async {
        guard let audio = unsavedAudio else { return }
        unsavedAudio = nil
        await self.audio.recorder.discard(audio)
    }

    @discardableResult
    private func send(_ event: RecordingEvent) -> Bool {
        guard let next = RecordingStateMachine.transition(from: phase, on: event) else { return false }
        phase = next
        return true
    }
}

/// What the speech-readiness banner shows and what its button does.
public struct SpeechBanner: Equatable, Sendable {
    public enum Action: Equatable, Sendable { case prepare, openSettings }
    public var message: String
    public var actionTitle: String?
    public var action: Action?
}

// MARK: - After recording

extension PracticeSessionViewModel {
    /// Transcribes the take, builds the report, saves it and asks for coaching.
    /// Each step checks the attempt is still current, so a cancelled take never lands.
    private func transcribeAndSave(_ audio: RecordedAudio, startedAt: Date, attempt thisAttempt: UUID) async {
        let outcome: TranscriptOutcome
        do {
            outcome = .transcript(try await speech.transcription.transcribe(audio, locale: locale))
        } catch {
            outcome = .unavailable(error as? TranscriptionIssue ?? .failed(error.localizedDescription))
        }
        guard attempt == thisAttempt else { return }
        switch outcome {
        case .transcript(let transcript): send(.transcribed(transcript))
        case .unavailable(let issue): send(.transcriptionUnavailable(issue))
        }

        guard case .analysing(let capturedAudio, let finalOutcome) = phase else { return }
        let report = analyzer.report(scenarioID: scenario.id, startedAt: startedAt, audio: capturedAudio, outcome: finalOutcome)
        send(.analysed(report))

        var session = PracticeSession(report: report)
        session.scenario = scenario
        do {
            try await storage.sessions.save(session)
            if attempt == thisAttempt { unsavedAudio = nil }
        } catch {
            // Keep the file for replay; it is deleted when the learner moves on.
            guard attempt == thisAttempt else { return }
            saveError = Strings.PracticeSession.thisAttemptCouldntBeSaved(error.localizedDescription)
            return
        }
        guard attempt == thisAttempt else { return }
        await coaching.coach(report, scenario: scenario)
    }
}
