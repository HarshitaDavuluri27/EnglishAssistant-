#if os(iOS) && canImport(Speech)
import Foundation
import Speech
import Domain

/// SFSpeechRecognizer restricted to on-device recognition. Fallback for devices
/// where SpeechAnalyzer isn't ready. Needs the speech recognition permission.
struct OnDeviceRecognizerEngine: OnDeviceSpeechEngine {
    func availability(for locale: Locale) async -> SpeechAvailability {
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

    func makeReady(for locale: Locale) async {
        guard SFSpeechRecognizer.authorizationStatus() == .notDetermined else { return }
        _ = await withCheckedContinuation { (continuation: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
    }

    func transcribe(fileAt url: URL, locale: Locale) async throws -> Transcript {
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
