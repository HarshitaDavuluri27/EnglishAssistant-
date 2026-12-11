import Foundation
import Testing
@testable import Domain

@Suite("Speech metrics")
struct SpeechMetricsTests {
    let calculator = SpeechMetricsCalculator()

    func transcript(_ text: String, segments: [TranscriptSegment] = []) -> Transcript {
        Transcript(text: text, segments: segments, localeIdentifier: "en-GB", engine: .fake)
    }

    @Test func wordsKeepContractions() {
        #expect(SpeechMetricsCalculator.words(in: "I've got a question, haven't I?") == ["i've", "got", "a", "question", "haven't", "i"])
        #expect(SpeechMetricsCalculator.words(in: "I’ll get back to you.") == ["i'll", "get", "back", "to", "you"])
    }

    @Test func paceAndFillers() {
        let audio = RecordedAudio(fileName: "a", duration: 30, levelSamples: [-20, -18])
        let text = "Um I went to the coast with my sister and erm we had fish and chips on the pier it was lovely"
        let m = calculator.metrics(for: audio, transcript: transcript(text))
        #expect(m.wordCount == 22)
        #expect(m.wordsPerMinute == 44)
        #expect(m.transcribedFillerCount == 2)
        #expect(m.flags == [.fillersMayBeUndercounted])
    }

    @Test func noPaceForShortRecordings() {
        let audio = RecordedAudio(fileName: "a", duration: 3)
        let m = calculator.metrics(for: audio, transcript: transcript("Yes, absolutely."))
        #expect(m.wordsPerMinute == nil)
        #expect(m.flags.contains(.tooShortForPace))
        #expect(m.flags.contains(.fewWords))
    }

    @Test func missingTranscriptGivesNoLanguageNumbers() {
        let audio = RecordedAudio(fileName: "a", duration: 12)
        let m = calculator.metrics(for: audio, transcript: nil)
        #expect(m.wordCount == nil)
        #expect(m.wordsPerMinute == nil)
        #expect(m.transcribedFillerCount == nil)
        #expect(m.flags.contains(.noTranscript))
    }

    @Test func lowLevelsAreFlaggedAsPossibleSilence() {
        let audio = RecordedAudio(fileName: "a", duration: 8, levelSamples: [-70, -65, -62])
        #expect(calculator.metrics(for: audio, transcript: nil).flags.contains(.possibleSilence))
    }

    @Test func noLevelSamplesIsNotSilence() {
        let audio = RecordedAudio(fileName: "a", duration: 8)
        #expect(!calculator.metrics(for: audio, transcript: nil).flags.contains(.possibleSilence))
    }

    @Test func interruptionIsFlagged() {
        let audio = RecordedAudio(fileName: "a", duration: 8, wasInterrupted: true)
        #expect(calculator.metrics(for: audio, transcript: nil).flags.contains(.interrupted))
    }

    @Test func longPausesNeedRealTimings() {
        let audio = RecordedAudio(fileName: "a", duration: 10)
        let timed = [
            TranscriptSegment(text: "Hello", start: 0, end: 1),
            TranscriptSegment(text: "there", start: 1.2, end: 2),
            TranscriptSegment(text: "friend", start: 4, end: 5),
        ]
        #expect(calculator.metrics(for: audio, transcript: transcript("Hello there friend", segments: timed)).longPauseCount == 1)

        let untimed = [TranscriptSegment(text: "Hello"), TranscriptSegment(text: "there")]
        #expect(calculator.metrics(for: audio, transcript: transcript("Hello there", segments: untimed)).longPauseCount == nil)
    }
}
