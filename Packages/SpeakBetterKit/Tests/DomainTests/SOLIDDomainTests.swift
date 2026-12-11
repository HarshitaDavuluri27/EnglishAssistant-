import Foundation
import Testing
@testable import Domain

@Suite("Session analyzer")
struct SessionAnalyzerTests {
    let audio = RecordedAudio(fileName: "a", duration: 30)

    @Test func transcriptOutcomeProducesMetrics() {
        let t = Transcript(text: "one two three four five six", localeIdentifier: "en-GB", engine: .fake)
        let report = SessionAnalyzer().report(scenarioID: "s", startedAt: Date(), audio: audio, outcome: .transcript(t))
        #expect(report.transcript == t)
        #expect(report.transcriptionIssue == nil)
        #expect(report.metrics.wordCount == 6)
        #expect(report.metrics.wordsPerMinute == 12)
    }

    @Test func unavailableOutcomeKeepsTheIssue() {
        let report = SessionAnalyzer().report(scenarioID: "s", startedAt: Date(), audio: audio, outcome: .unavailable(.engineUnavailable))
        #expect(report.transcript == nil)
        #expect(report.transcriptionIssue == .engineUnavailable)
        #expect(report.metrics.flags.contains(.noTranscript))
    }

    @Test func calculatorIsInjectable() {
        var calculator = SpeechMetricsCalculator()
        calculator.minimumDurationForPace = 60
        let t = Transcript(text: "one two three four five six", localeIdentifier: "en-GB", engine: .fake)
        let report = SessionAnalyzer(calculator: calculator).report(scenarioID: "s", startedAt: Date(), audio: audio, outcome: .transcript(t))
        #expect(report.metrics.wordsPerMinute == nil)
    }
}

@Suite("Combining speech engines")
struct SpeechAvailabilityCombinationTests {
    @Test func aReadyEngineAlwaysWins() {
        #expect(SpeechAvailability.combined([.needsDownload, .ready(.onDeviceRecognizer)]) == .ready(.onDeviceRecognizer))
        #expect(SpeechAvailability.combined([.ready(.speechAnalyzer), .ready(.onDeviceRecognizer)]) == .ready(.speechAnalyzer))
    }

    @Test func somethingTheLearnerCanFixBeatsADeadEnd() {
        #expect(SpeechAvailability.combined([.unavailable, .permissionRequired]) == .permissionRequired)
        #expect(SpeechAvailability.combined([.needsDownload, .permissionRequired]) == .needsDownload)
        #expect(SpeechAvailability.combined([.unsupportedLocale, .unavailable]) == .unsupportedLocale)
    }

    @Test func noEnginesMeansUnavailable() {
        #expect(SpeechAvailability.combined([]) == .unavailable)
    }

    @Test func everyNonReadyStateExplainsWhyThereIsNoTranscript() {
        #expect(SpeechAvailability.ready(.fake).transcriptionIssue == nil)
        #expect(SpeechAvailability.needsDownload.transcriptionIssue == .assetsNotInstalled)
        #expect(SpeechAvailability.permissionRequired.transcriptionIssue == .permissionNeeded)
        #expect(SpeechAvailability.permissionDenied.transcriptionIssue == .permissionDenied)
        #expect(SpeechAvailability.unsupportedLocale.transcriptionIssue == .unsupportedLocale)
        #expect(SpeechAvailability.unavailable.transcriptionIssue == .engineUnavailable)
    }
}
