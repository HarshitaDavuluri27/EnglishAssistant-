#if os(iOS) && canImport(Speech)
import AVFoundation
import CoreMedia
import Speech
import Domain

/// iOS 26 SpeechAnalyzer with SpeechTranscriber. No permission prompt; needs a
/// one-off language download.
struct SpeechAnalyzerEngine: OnDeviceSpeechEngine {
    func availability(for locale: Locale) async -> SpeechAvailability {
        guard SpeechTranscriber.isAvailable else { return .unavailable }
        guard let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) else { return .unsupportedLocale }
        switch await AssetInventory.status(forModules: [Self.makeTranscriber(locale: supported)]) {
        case .installed: return .ready(.speechAnalyzer)
        case .supported, .downloading: return .needsDownload
        case .unsupported: return .unsupportedLocale
        @unknown default: return .unavailable
        }
    }

    func makeReady(for locale: Locale) async {
        guard let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) else { return }
        do {
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [Self.makeTranscriber(locale: supported)]) {
                try await request.downloadAndInstall()
            }
        } catch {
            // The availability check afterwards reports the outcome.
        }
    }

    func transcribe(fileAt url: URL, locale: Locale) async throws -> Transcript {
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

        // The collector is an unstructured task, so it doesn't inherit our cancellation:
        // pass it on explicitly.
        return try await withTaskCancellationHandler {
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
                // Finish the analyzer so its results stream ends and the model is released,
                // whichever step failed.
                await analyzer.cancelAndFinishNow()
                collector.cancel()
                throw error as? TranscriptionIssue ?? TranscriptionIssue.failed(error.localizedDescription)
            }
        } onCancel: {
            collector.cancel()
        }
    }

    private static func makeTranscriber(locale: Locale) -> SpeechTranscriber {
        SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: [], attributeOptions: [.audioTimeRange])
    }
}
#endif
