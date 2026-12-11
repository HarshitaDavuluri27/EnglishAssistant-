import Foundation

// LearnEnglish (British Council) lessons, for personal use. The app keeps a small
// catalogue of links organised by level and skill and opens the real pages in an
// in-app browser. It never copies or stores their content, and can't read scores
// from their site, so the learner marks a lesson done. After a lesson, SpeakBetter
// asks its own follow-up questions on the same topic.

public enum LessonSkill: String, Codable, CaseIterable, Identifiable, Sendable {
    case grammar, listening, speaking, writing, reading

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .grammar: "Grammar"
        case .listening: "Listening"
        case .speaking: "Speaking"
        case .writing: "Writing"
        case .reading: "Reading"
        }
    }

    public var symbolName: String {
        switch self {
        case .grammar: "textformat"
        case .listening: "ear"
        case .speaking: "bubble.left.and.bubble.right"
        case .writing: "pencil.line"
        case .reading: "newspaper"
        }
    }

    /// The skill whose level this lesson's results count towards.
    public var languageSkill: LanguageSkill {
        switch self {
        // Reading lessons are answered in writing, so they build writing.
        case .grammar, .writing, .reading: .writing
        case .listening: .listening
        case .speaking: .speaking
        }
    }
}

/// A link to a LearnEnglish page, with the app's own notes about it.
public struct ExternalLesson: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var title: String
    public var level: CEFRLevel
    public var skill: LessonSkill
    public var url: URL
    /// The grammar point or theme, in the app's words. Drives the follow-up questions.
    public var focus: String
    /// Words that show the learner used the lesson's language (for the built-in check).
    public var focusKeywords: [String]
    /// A spoken follow-up question, original to SpeakBetter.
    public var speakingQuestion: String
    /// A written follow-up task, original to SpeakBetter.
    public var writingQuestion: String
    public var minutes: Int
    /// Who publishes the page, for attribution.
    public var source: String

    public var attribution: String {
        "From \(source). Opened for your personal study; nothing is copied into SpeakBetter."
    }
}

public enum LessonSources {
    public static let learnEnglish = "LearnEnglish (British Council)"
    public static let bbc = "BBC"
    public static let guardian = "The Guardian"
}

// MARK: - Follow-up questions

public enum AnswerMode: String, Codable, CaseIterable, Sendable {
    case spoken, written

    public var title: String {
        switch self {
        case .spoken: "Speak"
        case .written: "Write"
        }
    }
}

/// A question SpeakBetter asks after a lesson. Always original wording.
public struct FollowUpQuestion: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var lessonID: String
    public var prompt: String
    public var mode: AnswerMode
    public var focus: String
    public var focusKeywords: [String]
    public var level: CEFRLevel
    public var source: FeedbackSource

    public init(id: String, lessonID: String, prompt: String, mode: AnswerMode, focus: String, focusKeywords: [String],
                level: CEFRLevel, source: FeedbackSource) {
        self.id = id
        self.lessonID = lessonID
        self.prompt = prompt
        self.mode = mode
        self.focus = focus
        self.focusKeywords = focusKeywords
        self.level = level
        self.source = source
    }

    public var context: AnswerContext {
        AnswerContext(prompt: prompt, focus: focus, focusKeywords: focusKeywords, mode: mode, level: level)
    }

    /// A spoken question becomes a practice scenario, so it uses the same recorder.
    public func asScenario(lessonTitle: String) -> Scenario {
        Scenario(id: "lesson.\(id)", category: .freeSpeech, title: lessonTitle, prompt: prompt,
                 tip: "Try to use \(focus).", suggestedSeconds: LevelTips.suggestedSeconds(for: level),
                 level: level, focus: focus, origin: .lessonFollowUp(lessonID: lessonID))
    }
}

public protocol FollowUpQuestionProvider: Sendable {
    func questions(for lesson: ExternalLesson, level: CEFRLevel) async throws -> [FollowUpQuestion]
}

/// The catalogue's own questions: one to speak and one to write.
public struct CatalogueFollowUpProvider: FollowUpQuestionProvider {
    public init() {}

    public func questions(for lesson: ExternalLesson, level: CEFRLevel) async throws -> [FollowUpQuestion] {
        [
            FollowUpQuestion(id: lesson.id + ".speak", lessonID: lesson.id, prompt: lesson.speakingQuestion, mode: .spoken,
                             focus: lesson.focus, focusKeywords: lesson.focusKeywords, level: level, source: .builtInRules),
            FollowUpQuestion(id: lesson.id + ".write", lessonID: lesson.id, prompt: lesson.writingQuestion, mode: .written,
                             focus: lesson.focus, focusKeywords: lesson.focusKeywords, level: level, source: .builtInRules),
        ]
    }
}

/// Model output for follow-up questions, before checking.
public struct FollowUpDraft: Equatable, Sendable {
    public var prompt: String
    public var mode: String

    public init(prompt: String, mode: String) {
        self.prompt = prompt
        self.mode = mode
    }

    public static func validated(_ drafts: [FollowUpDraft], lesson: ExternalLesson, level: CEFRLevel) throws -> [FollowUpQuestion] {
        let questions = drafts.prefix(4).enumerated().compactMap { index, draft -> FollowUpQuestion? in
            let prompt = draft.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
            let words = SpeechMetricsCalculator.words(in: prompt).count
            guard words >= 4, words <= 60 else { return nil }
            let mode: AnswerMode = draft.mode.lowercased().hasPrefix("writ") ? .written : .spoken
            return FollowUpQuestion(id: "\(lesson.id).ai.\(index)", lessonID: lesson.id, prompt: prompt, mode: mode,
                                    focus: lesson.focus, focusKeywords: lesson.focusKeywords, level: level, source: .onDeviceModel)
        }
        guard !questions.isEmpty else { throw LanguageModelError.invalidResponse }
        return questions
    }
}

// MARK: - Progress

/// How the learner felt the LearnEnglish exercises went. Their site's scores can't be read.
public enum SelfRating: String, Codable, CaseIterable, Sendable {
    case mostlyRight, aboutHalf, foundItHard

    public var title: String {
        switch self {
        case .mostlyRight: "Got most right"
        case .aboutHalf: "About half"
        case .foundItHard: "Found it hard"
        }
    }

    public var rubric: RubricLevel {
        switch self {
        case .mostlyRight: .strong
        case .aboutHalf: .developing
        case .foundItHard: .needsPractice
        }
    }
}

public struct LessonCompletion: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var lessonID: String
    public var date: Date
    public var rating: SelfRating?

    public init(id: UUID = UUID(), lessonID: String, date: Date, rating: SelfRating?) {
        self.id = id
        self.lessonID = lessonID
        self.date = date
        self.rating = rating
    }
}

public protocol LessonProgressRepository: Sendable {
    func completions() async throws -> [LessonCompletion]
    func saveCompletion(_ completion: LessonCompletion) async throws
}

public protocol PracticeResultRepository: Sendable {
    func saveResult(_ result: PracticeResult) async throws
    /// Most recent first.
    func results(limit: Int) async throws -> [PracticeResult]
}
