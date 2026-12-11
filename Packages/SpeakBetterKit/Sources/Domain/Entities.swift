import Foundation

// MARK: - Learner profile

/// The learner's own goals and preferences. Stored only on the device.
public struct LearningProfile: Codable, Equatable, Sendable {
    public var displayName: String
    public var goals: [LearningGoal]
    /// The register the learner wants suggestions in, for example everyday or professional.
    public var preferredRegister: Register
    /// Minutes the learner wants to practise each day.
    public var dailyMinutes: Int
    /// A self-reported or indicative level. Never derived from a single recording.
    public var levelEstimate: CEFRLevel?
    public var weakAreas: [SkillArea]
    /// The locale used for speech, synthesis and suggestions. British English by default.
    public var speechLocaleIdentifier: String
    public var hasCompletedOnboarding: Bool

    public init(
        displayName: String = "",
        goals: [LearningGoal] = [.smallTalk, .naturalWording],
        preferredRegister: Register = .everyday,
        dailyMinutes: Int = 16,
        levelEstimate: CEFRLevel? = nil,
        weakAreas: [SkillArea] = [],
        speechLocaleIdentifier: String = "en-GB",
        hasCompletedOnboarding: Bool = false
    ) {
        self.displayName = displayName
        self.goals = goals
        self.preferredRegister = preferredRegister
        self.dailyMinutes = dailyMinutes
        self.levelEstimate = levelEstimate
        self.weakAreas = weakAreas
        self.speechLocaleIdentifier = speechLocaleIdentifier
        self.hasCompletedOnboarding = hasCompletedOnboarding
    }

    public var speechLocale: Locale { Locale(identifier: speechLocaleIdentifier) }

    public static let `default` = LearningProfile()
}

public enum LearningGoal: String, Codable, CaseIterable, Sendable {
    case smallTalk, networking, workplace, leadership, delivery, grammar, listening, naturalWording, pronunciation
}

public enum Register: String, Codable, CaseIterable, Sendable {
    case everyday, professional, formal
}

public enum CEFRLevel: String, Codable, CaseIterable, Comparable, Sendable {
    case a1 = "A1", a2 = "A2", b1 = "B1", b2 = "B2", c1 = "C1", c2 = "C2"

    public static func < (lhs: CEFRLevel, rhs: CEFRLevel) -> Bool {
        allCases.firstIndex(of: lhs)! < allCases.firstIndex(of: rhs)!
    }
}

public enum SkillArea: String, Codable, CaseIterable, Sendable {
    case energy, curiosity, fluency, confidence, grammar, naturalness, vocabulary, pronunciation, listening
}

// MARK: - Recording and transcript

/// A finished recording on disk. The audio itself is never altered.
public struct RecordedAudio: Codable, Equatable, Sendable {
    /// File name inside the app's protected recordings folder.
    public var fileName: String
    public var duration: TimeInterval
    /// Average input levels in dBFS sampled while recording, used for silence checks.
    public var levelSamples: [Float]
    /// True when a phone call, Siri or a route change cut the recording short.
    public var wasInterrupted: Bool

    public init(fileName: String, duration: TimeInterval, levelSamples: [Float] = [], wasInterrupted: Bool = false) {
        self.fileName = fileName
        self.duration = duration
        self.levelSamples = levelSamples
        self.wasInterrupted = wasInterrupted
    }
}

/// Which engine produced a transcript, so results can be compared fairly later.
public enum TranscriptionEngine: String, Codable, Sendable {
    /// iOS 26 SpeechAnalyzer with SpeechTranscriber, fully on device.
    case speechAnalyzer
    /// The older SFSpeechRecognizer, used on device only as a fallback.
    case onDeviceRecognizer
    /// Used by tests and previews.
    case fake
}

/// A span of recognised speech. Times come from the recogniser and are never invented.
public struct TranscriptSegment: Codable, Equatable, Sendable {
    public var text: String
    public var start: TimeInterval?
    public var end: TimeInterval?

    public init(text: String, start: TimeInterval? = nil, end: TimeInterval? = nil) {
        self.text = text
        self.start = start
        self.end = end
    }
}

/// The raw transcript exactly as recognised. Corrections are stored separately.
public struct Transcript: Codable, Equatable, Sendable {
    public var text: String
    public var segments: [TranscriptSegment]
    public var localeIdentifier: String
    public var engine: TranscriptionEngine

    public init(text: String, segments: [TranscriptSegment] = [], localeIdentifier: String, engine: TranscriptionEngine) {
        self.text = text
        self.segments = segments
        self.localeIdentifier = localeIdentifier
        self.engine = engine
    }

    public var isEmpty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

// MARK: - Session

/// One saved speaking attempt for a scenario.
public struct PracticeSession: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var scenarioID: String
    public var startedAt: Date
    public var audio: RecordedAudio
    public var transcript: Transcript?
    public var transcriptionIssue: TranscriptionIssue?
    public var metrics: SpeechMetrics

    public init(
        id: UUID = UUID(),
        scenarioID: String,
        startedAt: Date,
        audio: RecordedAudio,
        transcript: Transcript?,
        transcriptionIssue: TranscriptionIssue?,
        metrics: SpeechMetrics
    ) {
        self.id = id
        self.scenarioID = scenarioID
        self.startedAt = startedAt
        self.audio = audio
        self.transcript = transcript
        self.transcriptionIssue = transcriptionIssue
        self.metrics = metrics
    }

    public init(report: SessionReport) {
        self.init(
            id: report.id,
            scenarioID: report.scenarioID,
            startedAt: report.startedAt,
            audio: report.audio,
            transcript: report.transcript,
            transcriptionIssue: report.transcriptionIssue,
            metrics: report.metrics
        )
    }
}

/// What the learner sees straight after recording.
public struct SessionReport: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var scenarioID: String
    public var startedAt: Date
    public var audio: RecordedAudio
    public var transcript: Transcript?
    public var transcriptionIssue: TranscriptionIssue?
    public var metrics: SpeechMetrics

    public init(
        id: UUID = UUID(),
        scenarioID: String,
        startedAt: Date,
        audio: RecordedAudio,
        transcript: Transcript?,
        transcriptionIssue: TranscriptionIssue?,
        metrics: SpeechMetrics
    ) {
        self.id = id
        self.scenarioID = scenarioID
        self.startedAt = startedAt
        self.audio = audio
        self.transcript = transcript
        self.transcriptionIssue = transcriptionIssue
        self.metrics = metrics
    }
}

// MARK: - Expressions (My English)

/// A natural British alternative the learner wants to master.
public struct SavedExpression: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var original: String
    public var alternative: String
    public var explanation: String
    public var uses: [ExpressionUse]

    public init(id: UUID = UUID(), original: String, alternative: String, explanation: String, uses: [ExpressionUse] = []) {
        self.id = id
        self.original = original
        self.alternative = alternative
        self.explanation = explanation
        self.uses = uses
    }

    public var stage: MasteryStage { MasteryEvaluator().stage(for: uses) }
}
