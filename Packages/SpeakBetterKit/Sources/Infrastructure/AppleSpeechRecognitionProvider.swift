#if os(iOS) && canImport(Speech)
import AVFoundation
import CoreMedia
import Speech
import Domain

/// On-device transcription in British English.
///
/// 1. Prefers iOS 26's SpeechAnalyzer with SpeechTranscriber (no permission prompt,
///    better long-form accuracy, needs a one-off language download).
/// 2. Falls back to SFSpeechRecognizer with on-device recognition only.
/// 3. Otherwise reports why transcription isn't available. Audio never leaves the device.
public actor AppleSpeechRecognitionProvider: SpeechRecognitionProvider {
    private let store: AudioFileStore

    public init(store: AudioFileStore) {
        self.store = store
    }

    // MARK: Availability

    public func availability(for locale: Locale) async -> SpeechAvailability {
        let modern = await analyzerAvailability(for: locale)
        if modern == .ready(.speechAnalyzer) { return modern }
        let legacy = legacyAvailability(for: locale)
        if legacy.canTranscribe { return legacy }
        // Offer the download before older-engine problems: it's the better path.
        if modern == .needsDownload { return modern }
        return legacy
    }

    public func makeReady(for locale: Locale) async -> SpeechAvailability {
        if await analyzerAvailability(for: locale) == .needsDownload,
           let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) {
            let transcriber = Self.makeTranscriber(locale: supported)
            do {
                if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
                    try await request.downloadAndInstall()
                }
            } catch {
                // Reported through the availability returned below.
            }
        } else if legacyAvailability(for: locale) == .permissionRequired {
            _ = await withCheckedContinuation { (continuation: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
                SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
            }
        }
        return await availability(for: locale)
    }

    private func analyzerAvailability(for locale: Locale) async -> SpeechAvailability {
        guard SpeechTranscriber.isAvailable else { return .unavailable }
        guard let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) else { return .unsupportedLocale }
        let transcriber = Self.makeTranscriber(locale: supported)
        switch await AssetInventory.status(forModules: [transcriber]) {
        case .installed: return .ready(.speechAnalyzer)
        case .supported, .downloading: return .needsDownload
        case .unsupported: return .unsupportedLocale
        @unknown default: return .unavailable
        }
    }

    private func legacyAvailability(for locale: Locale) -> SpeechAvailability {
        guard let recognizer = SFSpeechRecognizer(locale: locale) else { return .unsupportedLocale }
        // Only on-device recognition: SpeakBetter does not send audio to a server.
        guard recognizer.supportsOnDeviceRecognition else { return .unavailable }
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: return recognizer.isAvailable ? .ready(.onDeviceRecognizer) : .unavailable
        case .notDetermined: return .permissionRequired
        case .denied, .restricted: return .permissionDenied
        @unknown default: return .unavailable
        }
    }

    // MARK: Transcription

    public func transcribe(_ audio: RecordedAudio, locale: Locale) async throws -> Transcript {
        let url = store.url(for: audio.fileName)
        switch await availability(for: locale) {
        case .ready(.speechAnalyzer):
            return try await transcribeWithAnalyzer(url: url, locale: locale)
        case .ready:
            return try await transcribeWithRecognizer(url: url, locale: locale)
        case .needsDownload:
            throw TranscriptionIssue.assetsNotInstalled
        case .permissionRequired:
            throw TranscriptionIssue.permissionNeeded
        case .permissionDenied:
            throw TranscriptionIssue.permissionDenied
        case .unsupportedLocale:
            throw TranscriptionIssue.unsupportedLocale
        case .unavailable:
            throw TranscriptionIssue.engineUnavailable
        }
    }

    private func transcribeWithAnalyzer(url: URL, locale: Locale) async throws -> Transcript {
        guard let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) else {
            throw TranscriptionIssue.unsupportedLocale
        }
        let file: AVAudioFile
        do {
            file = try AVAudioFile(forReading: url)
        } catch {
            throw TranscriptionIssue.failed("the recording couldn't be opened")
        }

        let transcriber = Self.makeTranscriber(locale: supported)
        let analyzer = SpeechAnalyzer(modules: [transcriber])

        let collector = Task { () throws -> [TranscriptSegment] in
            var segments: [TranscriptSegment] = []
            for try await result in transcriber.results where result.isFinal {
                let text = String(result.text.characters).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { continue }
                let range = result.range
                segments.append(TranscriptSegment(
                    text: text,
                    start: range.start.isNumeric ? range.start.seconds : nil,
                    end: range.end.isNumeric ? range.end.seconds : nil
                ))
            }
            return segments
        }

        do {
            if let lastSample = try await analyzer.analyzeSequence(from: file) {
                try await analyzer.finalizeAndFinish(through: lastSample)
            } else {
                await analyzer.cancelAndFinishNow()
            }
            let segments = try await collector.value
            return Transcript(
                text: segments.map(\.text).joined(separator: " "),
                segments: segments,
                localeIdentifier: supported.identifier,
                engine: .speechAnalyzer
            )
        } catch {
            collector.cancel()
            throw error as? TranscriptionIssue ?? TranscriptionIssue.failed(error.localizedDescription)
        }
    }

    private func transcribeWithRecognizer(url: URL, locale: Locale) async throws -> Transcript {
        guard let recognizer = SFSpeechRecognizer(locale: locale) else { throw TranscriptionIssue.unsupportedLocale }
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = false
        request.addsPunctuation = true

        // Keep the recogniser and its task alive until the final result arrives,
        // and cancel recognition if the caller is cancelled.
        let holder = RecognitionTaskHolder()
        let result: SFSpeechRecognitionResult = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let once = ResumeOnce()
                holder.set(recognizer.recognitionTask(with: request) { result, error in
                    if let error {
                        if once.claim() { continuation.resume(throwing: TranscriptionIssue.failed(error.localizedDescription)) }
                    } else if let result, result.isFinal {
                        if once.claim() { continuation.resume(returning: result) }
                    }
                })
            }
        } onCancel: {
            holder.cancel()
        }
        withExtendedLifetime(recognizer) {}
        holder.set(nil)

        let best = result.bestTranscription
        return Transcript(
            text: best.formattedString,
            segments: best.segments.map {
                TranscriptSegment(text: $0.substring, start: $0.timestamp, end: $0.timestamp + $0.duration)
            },
            localeIdentifier: locale.identifier,
            engine: .onDeviceRecognizer
        )
    }

    private static func makeTranscriber(locale: Locale) -> SpeechTranscriber {
        SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: [], attributeOptions: [.audioTimeRange])
    }
}

/// Holds the recognition task so it isn't released early and can be cancelled from any thread.
private final class RecognitionTaskHolder: @unchecked Sendable {
    private let lock = NSLock()
    private var task: SFSpeechRecognitionTask?
    private var isCancelled = false

    func set(_ task: SFSpeechRecognitionTask?) {
        lock.lock()
        self.task = task
        let cancelNow = isCancelled
        lock.unlock()
        if cancelNow { task?.cancel() }
    }

    func cancel() {
        lock.lock()
        isCancelled = true
        let task = self.task
        lock.unlock()
        task?.cancel()
    }
}

/// Makes sure a continuation is resumed exactly once.
private final class ResumeOnce: @unchecked Sendable {
    private let lock = NSLock()
    private var claimed = false

    func claim() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if claimed { return false }
        claimed = true
        return true
    }
}
#endif
