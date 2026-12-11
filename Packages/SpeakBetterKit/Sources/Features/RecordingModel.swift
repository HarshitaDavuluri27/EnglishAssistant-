import Foundation
import Observation
import Domain

/// Drives one push-to-talk practice turn: permission, recording, transcription
/// and the report. All state lives on the main actor; audio and speech work runs
/// in the injected services, off the main actor.
@MainActor
@Observable
public final class RecordingModel {
    public private(set) var phase: RecordingPhase = .idle
    public private(set) var speechAvailability: SpeechAvailability?
    public private(set) var isPreparingSpeech = false
    /// Latest input level from 0 (silent) to 1 (loud), for the level meter.
    public private(set) var inputLevel: Double = 0
    public private(set) var elapsed: TimeInterval = 0
    /// Set when the session could not be saved. The report is still shown.
    public private(set) var saveError: String?

    public let scenario: Scenario
    public var locale: Locale

    private let dependencies: AppDependencies
    private let calculator = SpeechMetricsCalculator()
    private var levelSamples: [Float] = []
    private var meterTask: Task<Void, Never>?
    private var eventsTask: Task<Void, Never>?
    /// Set synchronously when the finger lifts before recording has started,
    /// so a quick tap can't leave the microphone running.
    private var pendingStop = false
    /// A finished recording that hasn't been saved yet. Deleted if the attempt is abandoned.
    private var unsavedAudio: RecordedAudio?
    /// Changes on every new attempt so late results from a cancelled attempt are dropped.
    private var attempt = UUID()

    public init(scenario: Scenario, dependencies: AppDependencies, locale: Locale = Locale(identifier: "en-GB")) {
        self.scenario = scenario
        self.dependencies = dependencies
        self.locale = locale
    }

    // MARK: Speech readiness

    public func refreshSpeechAvailability() async {
        speechAvailability = await dependencies.speech.availability(for: locale)
    }

    /// Asks for speech permission or downloads the British English model.
    public func prepareSpeech() async {
        isPreparingSpeech = true
        speechAvailability = await dependencies.speech.makeReady(for: locale)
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

    /// Finger down on the record button (or VoiceOver activate while idle).
    public func beginRecording() async {
        guard send(.startRequested) else { return }
        let thisAttempt = UUID()
        attempt = thisAttempt
        levelSamples = []
        elapsed = 0
        saveError = nil
        await discardUnsavedAudio()

        var permission = await dependencies.recorder.microphonePermission()
        if permission == .undetermined {
            permission = await dependencies.recorder.requestMicrophonePermission() ? .granted : .denied
        }
        guard attempt == thisAttempt else { return }
        guard permission == .granted else {
            pendingStop = false
            send(.permissionDenied)
            return
        }
        send(.permissionGranted)

        do {
            try await dependencies.recorder.prepare()
            try await dependencies.recorder.start()
        } catch {
            guard attempt == thisAttempt else { return }
            pendingStop = false
            send(.prepareFailed(error as? RecordingFailure ?? .microphoneUnavailable))
            return
        }
        guard attempt == thisAttempt else {
            await dependencies.recorder.cancel()
            return
        }
        send(.prepared(at: dependencies.now()))
        startMonitoring()

        // The learner let go before the microphone was ready: stop straight away.
        if pendingStop {
            pendingStop = false
            await endRecording()
        }
    }

    /// Finger up on the record button.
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
        await dependencies.recorder.cancel()
        await discardUnsavedAudio()
    }

    /// Cancels only while the microphone is in use. Used when the screen goes away,
    /// so an answer that is already being transcribed still gets saved.
    public func cancelIfRecording() async {
        switch phase {
        case .requestingPermission, .preparing, .recording: await cancel()
        default: break
        }
    }

    /// Back to the start after a report or failure.
    public func reset() {
        send(.reset)
        inputLevel = 0
        elapsed = 0
        Task { await discardUnsavedAudio() }
    }

    public func playRecording() async {
        guard case .report(let report) = phase else { return }
        try? await dependencies.playback.play(report.audio)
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
        stopMonitoring()

        var audio: RecordedAudio
        do {
            audio = try await dependencies.recorder.stop()
        } catch {
            guard attempt == thisAttempt else { return }
            send(.recordingFailed(error as? RecordingFailure ?? .recordingFailed(error.localizedDescription)))
            return
        }
        guard attempt == thisAttempt else {
            await dependencies.recorder.discard(audio)
            return
        }
        unsavedAudio = audio
        audio.levelSamples = levelSamples
        audio.wasInterrupted = interrupted
        guard send(.captured(audio)), case .transcribing = phase else {
            // Too short to keep.
            await discardUnsavedAudio()
            return
        }

        let outcome: TranscriptOutcome
        do {
            outcome = .transcript(try await dependencies.speech.transcribe(audio, locale: locale))
        } catch {
            outcome = .unavailable(error as? TranscriptionIssue ?? .failed(error.localizedDescription))
        }
        guard attempt == thisAttempt else { return }
        switch outcome {
        case .transcript(let transcript): send(.transcribed(transcript))
        case .unavailable(let issue): send(.transcriptionUnavailable(issue))
        }

        guard case .analysing(let capturedAudio, let finalOutcome) = phase else { return }
        var transcript: Transcript?
        var issue: TranscriptionIssue?
        switch finalOutcome {
        case .transcript(let t): transcript = t
        case .unavailable(let i): issue = i
        }
        let report = SessionReport(
            scenarioID: scenario.id,
            startedAt: startedAt,
            audio: capturedAudio,
            transcript: transcript,
            transcriptionIssue: issue,
            metrics: calculator.metrics(for: capturedAudio, transcript: transcript)
        )
        send(.analysed(report))

        do {
            try await dependencies.repository.save(PracticeSession(report: report))
            if attempt == thisAttempt { unsavedAudio = nil }
        } catch {
            // Keep the file for replay; it is deleted when the learner moves on.
            guard attempt == thisAttempt else { return }
            saveError = "This attempt couldn't be saved: \(error.localizedDescription)"
        }
    }

    private func startMonitoring() {
        let recorder = dependencies.recorder
        let start = dependencies.now()
        meterTask = Task { [weak self] in
            while !Task.isCancelled {
                let level = await recorder.currentLevel()
                guard let self, !Task.isCancelled else { return }
                if let level {
                    self.levelSamples.append(level)
                    self.inputLevel = Self.normalised(level)
                }
                self.elapsed = self.dependencies.now().timeIntervalSince(start)
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
        let events = recorder.events()
        eventsTask = Task { [weak self] in
            for await event in events {
                guard let self else { return }
                await self.handle(event)
            }
        }
    }

    private func stopMonitoring() {
        meterTask?.cancel()
        meterTask = nil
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
            await dependencies.recorder.cancel()
        case .interruptionEnded:
            break
        }
    }

    private func discardUnsavedAudio() async {
        guard let audio = unsavedAudio else { return }
        unsavedAudio = nil
        await dependencies.recorder.discard(audio)
    }

    /// Maps dBFS (-60…0) to 0…1 for the meter.
    static func normalised(_ decibels: Float) -> Double {
        let clamped = min(max(Double(decibels), -60), 0)
        return (clamped + 60) / 60
    }

    @discardableResult
    private func send(_ event: RecordingEvent) -> Bool {
        guard let next = RecordingStateMachine.transition(from: phase, on: event) else { return false }
        phase = next
        return true
    }
}
