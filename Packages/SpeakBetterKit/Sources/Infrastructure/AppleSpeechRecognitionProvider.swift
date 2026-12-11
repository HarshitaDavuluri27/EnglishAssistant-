#if os(iOS) && canImport(Speech)
import Foundation
import Domain

/// One on-device speech engine. To add another (for example WhisperKit), write a
/// new conforming type and add it to the provider's list; nothing else changes.
protocol OnDeviceSpeechEngine: Sendable {
    func availability(for locale: Locale) async -> SpeechAvailability
    /// Requests permission or downloads assets if this engine needs it.
    func makeReady(for locale: Locale) async
    func transcribe(fileAt url: URL, locale: Locale) async throws -> Transcript
}

/// On-device transcription in British English. Tries engines in preference order:
///
/// 1. `SpeechAnalyzerEngine`: iOS 26 SpeechAnalyzer + SpeechTranscriber.
/// 2. `OnDeviceRecognizerEngine`: SFSpeechRecognizer, on device only.
///
/// Audio never leaves the device.
public actor AppleSpeechRecognitionProvider: SpeechSetupService, SpeechTranscriptionService {
    private let store: AudioFileStore
    private let engines: [any OnDeviceSpeechEngine]

    public init(store: AudioFileStore) {
        self.init(store: store, engines: [SpeechAnalyzerEngine(), OnDeviceRecognizerEngine()])
    }

    init(store: AudioFileStore, engines: [any OnDeviceSpeechEngine]) {
        self.store = store
        self.engines = engines
    }

    public func availability(for locale: Locale) async -> SpeechAvailability {
        var states: [SpeechAvailability] = []
        for engine in engines {
            states.append(await engine.availability(for: locale))
        }
        return .combined(states)
    }

    public func makeReady(for locale: Locale) async -> SpeechAvailability {
        // Set up the most useful engine: the one whose state the learner can act on.
        var best: (engine: any OnDeviceSpeechEngine, state: SpeechAvailability)?
        for engine in engines {
            let state = await engine.availability(for: locale)
            if state.canTranscribe { return state }
            if best.map({ state.actionability > $0.state.actionability }) ?? true {
                best = (engine, state)
            }
        }
        if let best, best.state == .needsDownload || best.state == .permissionRequired {
            await best.engine.makeReady(for: locale)
        }
        return await availability(for: locale)
    }

    public func transcribe(_ audio: RecordedAudio, locale: Locale) async throws -> Transcript {
        var states: [SpeechAvailability] = []
        for engine in engines {
            let state = await engine.availability(for: locale)
            if state.canTranscribe {
                return try await engine.transcribe(fileAt: store.url(for: audio.fileName), locale: locale)
            }
            states.append(state)
        }
        throw SpeechAvailability.combined(states).transcriptionIssue ?? .engineUnavailable
    }
}
#endif
