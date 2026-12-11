import Foundation

// MARK: - Skills and levels

/// The three skills the learner wants to take from B1 to C2. Each has its own
/// working level, because people rarely improve them at the same speed.
public enum LanguageSkill: String, Codable, CaseIterable, Identifiable, Sendable {
    case speaking, listening, writing

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .speaking: "Speaking"
        case .listening: "Listening"
        case .writing: "Writing"
        }
    }

    public var symbolName: String {
        switch self {
        case .speaking: "mic"
        case .listening: "ear"
        case .writing: "pencil.line"
        }
    }
}

extension CEFRLevel {
    /// The level above, or nil at C2.
    public var next: CEFRLevel? {
        let all = Self.allCases
        let index = all.firstIndex(of: self)!
        return index + 1 < all.count ? all[index + 1] : nil
    }

    /// The level below, or nil at A1.
    public var previous: CEFRLevel? {
        let all = Self.allCases
        let index = all.firstIndex(of: self)!
        return index > 0 ? all[index - 1] : nil
    }

    public var name: String {
        switch self {
        case .a1: "Beginner"
        case .a2: "Elementary"
        case .b1: "Intermediate"
        case .b2: "Upper intermediate"
        case .c1: "Advanced"
        case .c2: "Proficient"
        }
    }

    /// For example "B1 Intermediate".
    public var title: String { "\(rawValue) \(name)" }

    /// Number of levels from this one to another (negative when the other is lower).
    public func steps(to other: CEFRLevel) -> Int {
        Self.allCases.firstIndex(of: other)! - Self.allCases.firstIndex(of: self)!
    }
}

/// What each level looks like for each skill, in the app's own plain words.
/// CEFR is a reference here, never a formal grade. Also used to tell the on-device
/// model how demanding content and feedback should be.
public enum LevelDescriptors {
    public static func description(of level: CEFRLevel, for skill: LanguageSkill) -> String {
        switch (skill, level) {
        case (.speaking, .a1), (.speaking, .a2):
            "Short, simple exchanges about familiar things, with pauses to find words."
        case (.speaking, .b1):
            "Keeps a conversation going on familiar topics, though answers can be short and simple."
        case (.speaking, .b2):
            "Talks fluently with a range of linking words, gives reasons and asks natural follow-up questions."
        case (.speaking, .c1):
            "Expresses ideas fluently and flexibly, chooses phrases to soften or stress a point, and handles banter."
        case (.speaking, .c2):
            "Speaks effortlessly and precisely, with idioms, humour and subtle shades of meaning."
        case (.listening, .a1), (.listening, .a2):
            "Understands slow, clear speech about everyday needs."
        case (.listening, .b1):
            "Follows the main points of clear speech on everyday and work topics."
        case (.listening, .b2):
            "Follows longer talks and broadcasts, including some complex arguments."
        case (.listening, .c1):
            "Understands extended speech even when it isn't clearly structured, including attitude and implied meaning."
        case (.listening, .c2):
            "Understands any kind of spoken English at natural speed, including fast native speakers and regional accents."
        case (.writing, .a1), (.writing, .a2):
            "Writes short, simple notes and messages."
        case (.writing, .b1):
            "Writes simple connected text on familiar topics, such as emails and short reviews."
        case (.writing, .b2):
            "Writes clear, detailed text that argues a point, with good control of grammar."
        case (.writing, .c1):
            "Writes well-structured text on complex subjects, choosing a style for the reader."
        case (.writing, .c2):
            "Writes smoothly flowing, precise text in an appropriate style, with a logical structure that helps the reader."
        }
    }

    /// Language a learner at this level should be stretching towards.
    public static func stretchGoals(for level: CEFRLevel) -> [String] {
        switch level {
        case .a1, .a2, .b1:
            ["present perfect for experiences", "linking words such as because, although and so", "follow-up questions", "adding one specific detail"]
        case .b2:
            ["conditionals and wishes", "phrasal verbs in context", "softening phrases such as I'd say and to be honest", "contrast with whereas and despite"]
        case .c1:
            ["cleft sentences for emphasis", "participle clauses", "idiomatic collocations", "hedging and understatement"]
        case .c2:
            ["inversion for emphasis", "precise near-synonyms", "humour and irony", "register shifts for the listener"]
        }
    }
}

// MARK: - Results and progression

/// The four-level rubric from the plan. Mapped to a number only for progression.
public enum RubricLevel: Int, Codable, CaseIterable, Comparable, Sendable {
    case needsPractice = 1, developing, effective, strong

    public static func < (lhs: RubricLevel, rhs: RubricLevel) -> Bool { lhs.rawValue < rhs.rawValue }

    public var title: String {
        switch self {
        case .needsPractice: "Needs practice"
        case .developing: "Developing"
        case .effective: "Effective"
        case .strong: "Strong"
        }
    }

    public var score: Double { Double(rawValue) / 4 }

    /// The nearest rubric level for a score from 0 to 1.
    public init(score: Double) {
        let clamped = min(max(score, 0), 1)
        self = RubricLevel(rawValue: max(1, Int((clamped * 4).rounded()))) ?? .needsPractice
    }
}

/// What produced a piece of feedback, so the learner knows how much to trust it.
public enum FeedbackSource: String, Codable, Sendable {
    /// Apple's on-device language model.
    case onDeviceModel
    /// The app's own rules, which work on every iPhone.
    case builtInRules
}

/// The kind of practice that produced a result.
public enum PracticeKind: String, Codable, CaseIterable, Sendable {
    case conversation, lessonFollowUp, writing, listeningLesson
}

/// One assessed piece of practice. Feeds level progression.
public struct PracticeResult: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var date: Date
    public var skill: LanguageSkill
    /// The working level the learner was practising at.
    public var level: CEFRLevel
    public var kind: PracticeKind
    public var rubric: RubricLevel
    public var source: FeedbackSource
    /// A short label such as the scenario or lesson title.
    public var title: String

    public init(id: UUID = UUID(), date: Date, skill: LanguageSkill, level: CEFRLevel, kind: PracticeKind,
                rubric: RubricLevel, source: FeedbackSource, title: String) {
        self.id = id
        self.date = date
        self.skill = skill
        self.level = level
        self.kind = kind
        self.rubric = rubric
        self.source = source
        self.title = title
    }

    /// Only results judged with real evidence count towards a level change. Built-in
    /// checks can't judge grammar in writing or lesson answers, so those are kept but
    /// don't count. Conversation rules measure real signals, and a listening lesson
    /// uses the learner's own rating of the exercises.
    public var countsTowardsLevel: Bool {
        switch (kind, source) {
        case (.writing, .builtInRules), (.lessonFollowUp, .builtInRules): false
        default: true
        }
    }
}

/// What the app suggests about a skill's working level. The learner always decides.
public enum LevelSuggestion: Equatable, Sendable {
    case keepPractising
    case readyToMoveUp(CEFRLevel)
    case considerEasierLevel(CEFRLevel)
}

public struct SkillProgress: Equatable, Sendable {
    public var skill: LanguageSkill
    public var level: CEFRLevel
    /// Recent counted results at this level that were Effective or better.
    public var goodResults: Int
    /// How many are needed in the window.
    public var needed: Int
    /// 0...1 towards being ready to move up.
    public var fraction: Double
    public var suggestion: LevelSuggestion
}

/// Decides when a skill is ready to move up a level. Several results across
/// different days are needed: one good recording is never enough (plan: never a
/// level from a single recording).
public struct LevelProgressPolicy: Sendable {
    /// How many recent results are looked at.
    public var window: Int
    /// How many in the window must be Effective or Strong.
    public var requiredGood: Int
    /// Good results must come from at least this many different days.
    public var requiredDays: Int
    /// Average score below which an easier level is suggested.
    public var struggleScore: Double

    public init(window: Int = 8, requiredGood: Int = 6, requiredDays: Int = 3, struggleScore: Double = 0.4) {
        self.window = window
        self.requiredGood = requiredGood
        self.requiredDays = requiredDays
        self.struggleScore = struggleScore
    }

    public func progress(for skill: LanguageSkill, at level: CEFRLevel, results: [PracticeResult], calendar: Calendar = .current) -> SkillProgress {
        let recent = results
            .filter { $0.skill == skill && $0.level == level && $0.countsTowardsLevel }
            .sorted { $0.date > $1.date }
            .prefix(window)
        let good = recent.filter { $0.rubric >= .effective }
        let days = Set(good.map { calendar.startOfDay(for: $0.date) }).count
        let fraction = min(1, Double(good.count) / Double(requiredGood)) * (days >= requiredDays ? 1 : min(1, Double(days + 1) / Double(requiredDays + 1)))

        var suggestion = LevelSuggestion.keepPractising
        if good.count >= requiredGood, days >= requiredDays, let next = level.next {
            suggestion = .readyToMoveUp(next)
        } else if recent.count >= window {
            let average = recent.map(\.rubric.score).reduce(0, +) / Double(recent.count)
            if average < struggleScore, let previous = level.previous {
                suggestion = .considerEasierLevel(previous)
            }
        }
        return SkillProgress(skill: skill, level: level, goodResults: good.count, needed: requiredGood,
                             fraction: good.count >= requiredGood && days >= requiredDays ? 1 : fraction,
                             suggestion: suggestion)
    }
}

// MARK: - Roadmap and daily guidance

/// How far the learner is from their target, and roughly how long it might take.
/// Based on the common guideline of about 200 guided learning hours per CEFR level.
/// It is an estimate to plan with, not a promise.
public struct LevelRoadmap: Equatable, Sendable {
    public struct Milestone: Equatable, Sendable, Identifiable {
        public var level: CEFRLevel
        /// Estimated weeks from today at the current daily time.
        public var weeksFromNow: Int
        public var id: String { level.rawValue }
    }

    public static let hoursPerLevel: Double = 200

    public var current: CEFRLevel
    public var target: CEFRLevel
    public var dailyMinutes: Int
    public var milestones: [Milestone]

    /// - Parameter progressInCurrentLevel: 0...1, how far through the current level the
    ///   learner already is (from `SkillProgress.fraction`).
    public init(current: CEFRLevel, target: CEFRLevel, dailyMinutes: Int, progressInCurrentLevel: Double = 0) {
        let minutes = max(dailyMinutes, 1)
        self.current = current
        self.target = target
        self.dailyMinutes = minutes
        var milestones: [Milestone] = []
        var hours = Self.hoursPerLevel * (1 - min(max(progressInCurrentLevel, 0), 1))
        var level = current
        while level < target, let next = level.next {
            milestones.append(Milestone(level: next, weeksFromNow: Self.weeks(hours: hours, dailyMinutes: minutes)))
            hours += Self.hoursPerLevel
            level = next
        }
        self.milestones = milestones
    }

    public static func weeks(hours: Double, dailyMinutes: Int) -> Int {
        Int((hours * 60 / Double(max(dailyMinutes, 1)) / 7).rounded(.up))
    }

    /// Daily minutes suggested for a level: higher levels need longer, richer practice.
    public static func suggestedDailyMinutes(for level: CEFRLevel) -> Int {
        switch level {
        case .a1, .a2: 15
        case .b1: 20
        case .b2: 25
        case .c1, .c2: 30
        }
    }
}

/// The skill that needs the most attention: the lowest working level, then the
/// weakest recent results. The daily plan gives it extra time.
public enum FocusSkillChooser {
    public static func focusSkill(profile: LearningProfile, results: [PracticeResult]) -> LanguageSkill {
        func averageScore(_ skill: LanguageSkill) -> Double {
            let recent = results.filter { $0.skill == skill }.sorted { $0.date > $1.date }.prefix(10)
            guard !recent.isEmpty else { return 0.5 }
            return recent.map(\.rubric.score).reduce(0, +) / Double(recent.count)
        }
        return LanguageSkill.allCases.min { a, b in
            let la = profile.level(for: a), lb = profile.level(for: b)
            if la != lb { return la < lb }
            let sa = averageScore(a), sb = averageScore(b)
            if sa != sb { return sa < sb }
            return LanguageSkill.allCases.firstIndex(of: a)! < LanguageSkill.allCases.firstIndex(of: b)!
        }!
    }
}

/// A regular, short re-check of the working levels, so they keep up with reality.
public struct LevelCheckSchedule: Sendable {
    public var intervalDays: Int

    public init(intervalDays: Int = 28) {
        self.intervalDays = intervalDays
    }

    public func isDue(lastCheck: Date?, now: Date, calendar: Calendar = .current) -> Bool {
        guard let lastCheck else { return true }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastCheck), to: calendar.startOfDay(for: now)).day ?? 0
        return days >= intervalDays
    }
}
