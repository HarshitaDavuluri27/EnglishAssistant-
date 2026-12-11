import Foundation

/// Deterministic measurements from one recording. A value is nil when it could
/// not be measured honestly, never a guess.
public struct SpeechMetrics: Codable, Equatable, Sendable {
    public var duration: TimeInterval
    public var wordCount: Int?
    public var wordsPerMinute: Double?
    /// Fillers such as "um" and "erm" that appear in the transcript. Recognisers
    /// often drop fillers, so this is a lower bound.
    public var transcribedFillerCount: Int?
    /// Gaps of at least `longPauseThreshold` between timed segments. Nil when the
    /// recogniser gave no timings.
    public var longPauseCount: Int?
    public var flags: Set<QualityFlag>

    public init(
        duration: TimeInterval,
        wordCount: Int? = nil,
        wordsPerMinute: Double? = nil,
        transcribedFillerCount: Int? = nil,
        longPauseCount: Int? = nil,
        flags: Set<QualityFlag> = []
    ) {
        self.duration = duration
        self.wordCount = wordCount
        self.wordsPerMinute = wordsPerMinute
        self.transcribedFillerCount = transcribedFillerCount
        self.longPauseCount = longPauseCount
        self.flags = flags
    }
}

/// Warnings shown instead of a confident number when the signal is weak.
public enum QualityFlag: String, Codable, CaseIterable, Sendable {
    /// Too short for a pace measurement.
    case tooShortForPace
    /// The input level stayed very low. Maybe the wrong microphone or a quiet room.
    case possibleSilence
    case noTranscript
    case fewWords
    case interrupted
    /// Fillers in the transcript are a lower bound because recognisers often drop them.
    case fillersMayBeUndercounted
}

public struct SpeechMetricsCalculator: Sendable {
    public static let fillerWords: Set<String> = ["um", "umm", "uh", "uhh", "er", "erm", "ah", "hmm", "mm"]

    /// Pace is only reported for at least this much audio.
    public var minimumDurationForPace: TimeInterval = 5
    /// Fewer words than this gets a `fewWords` flag.
    public var minimumWordsForAnalysis: Int = 5
    /// Average level in dBFS below which the whole take counts as near-silent.
    public var silenceThreshold: Float = -50
    public var longPauseThreshold: TimeInterval = 1.0

    public init() {}

    public func metrics(for audio: RecordedAudio, transcript: Transcript?) -> SpeechMetrics {
        var flags = Set<QualityFlag>()
        if audio.wasInterrupted { flags.insert(.interrupted) }
        if isProbablySilent(audio.levelSamples) { flags.insert(.possibleSilence) }
        if audio.duration < minimumDurationForPace { flags.insert(.tooShortForPace) }

        guard let transcript, !transcript.isEmpty else {
            flags.insert(.noTranscript)
            return SpeechMetrics(duration: audio.duration, flags: flags)
        }

        let words = Self.words(in: transcript.text)
        let fillers = words.count(where: { Self.fillerWords.contains($0) })
        if words.count < minimumWordsForAnalysis { flags.insert(.fewWords) }
        flags.insert(.fillersMayBeUndercounted)

        var wpm: Double?
        if audio.duration >= minimumDurationForPace, !words.isEmpty {
            wpm = (Double(words.count) / audio.duration * 60).rounded()
        }

        return SpeechMetrics(
            duration: audio.duration,
            wordCount: words.count,
            wordsPerMinute: wpm,
            transcribedFillerCount: fillers,
            longPauseCount: longPauses(in: transcript.segments),
            flags: flags
        )
    }

    /// Lowercased words. Apostrophes stay inside words, so "I've" is one word.
    public static func words(in text: String) -> [String] {
        text.lowercased()
            .replacing("’", with: "'")
            .split { !($0.isLetter || $0.isNumber || $0 == "'") }
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "'")) }
            .filter { !$0.isEmpty }
    }

    func isProbablySilent(_ samples: [Float]) -> Bool {
        guard !samples.isEmpty else { return false }
        return (samples.max() ?? -160) < silenceThreshold
    }

    func longPauses(in segments: [TranscriptSegment]) -> Int? {
        let timed = segments.compactMap { s -> (TimeInterval, TimeInterval)? in
            guard let start = s.start, let end = s.end else { return nil }
            return (start, end)
        }
        guard timed.count == segments.count, timed.count >= 2 else { return nil }
        let sorted = timed.sorted { $0.0 < $1.0 }
        return zip(sorted, sorted.dropFirst()).count(where: { previous, next in next.0 - previous.1 >= longPauseThreshold })
    }
}
