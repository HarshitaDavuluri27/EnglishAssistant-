import Foundation

/// Turns a finished recording and its transcription outcome into the report the
/// learner sees. One job: analysis. Recording and saving live elsewhere.
public struct SessionAnalyzer: Sendable {
    public var calculator: SpeechMetricsCalculator

    public init(calculator: SpeechMetricsCalculator = SpeechMetricsCalculator()) {
        self.calculator = calculator
    }

    public func report(scenarioID: String, startedAt: Date, audio: RecordedAudio, outcome: TranscriptOutcome) -> SessionReport {
        var transcript: Transcript?
        var issue: TranscriptionIssue?
        switch outcome {
        case .transcript(let t): transcript = t
        case .unavailable(let i): issue = i
        }
        return SessionReport(
            scenarioID: scenarioID,
            startedAt: startedAt,
            audio: audio,
            transcript: transcript,
            transcriptionIssue: issue,
            metrics: calculator.metrics(for: audio, transcript: transcript)
        )
    }
}
