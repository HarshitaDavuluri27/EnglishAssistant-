import Foundation
import Observation
import Domain

// Learn tab: LearnEnglish (British Council) lessons by level and skill, follow-up
// questions with a grammar check, and C1 to C2 challenges. Lessons open at the
// original source; nothing from their site is copied, and the learner marks
// lessons done because the site's scores can't be read.

// MARK: - Shared wording

extension LanguageModelAvailability {
    /// What the Learn tab says about Apple Intelligence. Nil when it's ready.
    public var learnNotice: String? {
        switch self {
        case .available: nil
        case .deviceNotEligible:
            "This iPhone can't run Apple Intelligence, so you'll get SpeakBetter's own questions and a simpler check without grammar corrections."
        case .notEnabled:
            "Turn on Apple Intelligence in Settings to get fresh questions and grammar corrections. Until then, SpeakBetter's own questions are used."
        case .notReady:
            "Apple Intelligence is still getting ready on this iPhone. SpeakBetter's own questions are used for now."
        case .unavailable:
            "Apple Intelligence isn't available right now, so SpeakBetter's own questions and a simpler check are used."
        }
    }
}

extension FeedbackSource {
    public var questionsLabel: String {
        switch self {
        case .onDeviceModel: "Written for you by Apple Intelligence on your iPhone"
        case .builtInRules: "SpeakBetter's own questions"
        }
    }

    public var checkLabel: String {
        switch self {
        case .onDeviceModel: "Checked by Apple Intelligence on your iPhone"
        case .builtInRules: "Built-in check: length and key language only, no grammar corrections"
        }
    }
}

enum LearnFormat {
    static func shortDate(_ date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "d MMM"
        return formatter.string(from: date)
    }

    static func doneText(_ completions: [LessonCompletion], calendar: Calendar) -> String? {
        guard let latest = completions.max(by: { $0.date < $1.date }) else { return nil }
        let date = shortDate(latest.date, calendar: calendar)
        return completions.count == 1 ? "Done \(date)" : "Done \(completions.count) times, last \(date)"
    }
}

/// Runs the coaching providers away from the main actor, so the closures passed to
/// `Preferred.run` never cross an isolation boundary.
enum CoachingCalls {
    nonisolated static func check(_ answer: String, context: AnswerContext,
                                  with checker: Preferred<any AnswerChecker>) async throws -> AnswerFeedback {
        try await checker.run { try await $0.check(answer: answer, context: context) }
    }

    nonisolated static func questions(for lesson: ExternalLesson, level: CEFRLevel,
                                      with provider: Preferred<any FollowUpQuestionProvider>) async throws -> [FollowUpQuestion] {
        try await provider.run { try await $0.questions(for: lesson, level: level) }
    }

    nonisolated static func challenge(for request: ChallengeRequest,
                                      with generator: Preferred<any ChallengeGenerator>) async throws -> Scenario {
        try await generator.run { try await $0.challenge(for: request) }
    }
}

// MARK: - Lesson list

@MainActor
@Observable
public final class LearnViewModel {
    public struct LessonRow: Identifiable, Equatable, Sendable {
        public var lesson: ExternalLesson
        public var doneText: String?
        public var id: String { lesson.id }
        public var isDone: Bool { doneText != nil }
        public var detailText: String { "\(lesson.level.rawValue) · \(lesson.skill.title) · \(lesson.minutes) min" }
    }

    public struct Section: Identifiable, Equatable, Sendable {
        public var id: String
        public var title: String
        public var subtitle: String
        public var rows: [LessonRow]
    }

    /// Nil shows every skill.
    public var selectedSkill: LessonSkill? { didSet { rebuild() } }
    /// Nil follows the learner's working level.
    public var levelOverride: CEFRLevel? { didSet { rebuild() } }

    public private(set) var sections: [Section] = []
    /// Authentic British material shown on the "Road to C2" card below C1.
    public private(set) var roadToC2Rows: [LessonRow] = []
    public private(set) var progressText = ""
    public private(set) var modelNotice: String?
    public private(set) var errorMessage: String?

    public let skills = LessonSkill.allCases
    public let levels = CEFRLevel.allCases.filter { $0 >= .b1 }
    public let challengeKinds = ChallengeKind.allCases
    public let attribution = "Lessons open on LearnEnglish from the British Council, for your personal study. Their pages aren't copied into SpeakBetter, so mark a lesson done when you finish it."

    private let profiles: any ProfileRepository
    private let lessonStore: any LessonProgressRepository
    private let status: any LanguageModelStatusService
    private let catalogue: [ExternalLesson]
    private let calendar: Calendar
    private var profile = LearningProfile.default
    private var completions: [LessonCompletion] = []

    public init(profiles: any ProfileRepository, lessons: any LessonProgressRepository, status: any LanguageModelStatusService,
                catalogue: [ExternalLesson] = LessonCatalogue.all, calendar: Calendar = .current) {
        self.profiles = profiles
        self.lessonStore = lessons
        self.status = status
        self.catalogue = catalogue
        self.calendar = calendar
        rebuild()
    }

    /// The learner's own level for the chosen skill, or their lowest skill level when showing all.
    public var automaticLevel: CEFRLevel {
        if let selectedSkill { return profile.level(for: selectedSkill.languageSkill) }
        return LanguageSkill.allCases.map { profile.level(for: $0) }.min() ?? .b1
    }

    public var browsingLevel: CEFRLevel { levelOverride ?? automaticLevel }

    public var levelMenuTitle: String {
        levelOverride == nil ? "Level: \(browsingLevel.rawValue) (yours)" : "Level: \(browsingLevel.rawValue)"
    }

    public func load() async {
        do {
            profile = try await profiles.loadProfile()
            completions = try await lessonStore.completions()
            errorMessage = nil
        } catch {
            errorMessage = "Your lesson progress couldn't be loaded: \(error.localizedDescription)"
        }
        modelNotice = await status.availability().learnNotice
        rebuild()
    }

    /// Picks up lessons marked done on the detail screen.
    public func refreshCompletions() async {
        guard let latest = try? await lessonStore.completions() else { return }
        completions = latest
        rebuild()
    }

    private func row(_ lesson: ExternalLesson) -> LessonRow {
        LessonRow(lesson: lesson, doneText: LearnFormat.doneText(completions.filter { $0.lessonID == lesson.id }, calendar: calendar))
    }

    private func rebuild() {
        let level = browsingLevel
        let levels: Set<CEFRLevel> = level >= .c1 ? [.c1, .c2] : [level, level.next ?? level]
        let lessons = catalogue
            .filter { levels.contains($0.level) && (selectedSkill == nil || $0.skill == selectedSkill) }
            .sorted { ($0.level, $0.skill.rawValue, $0.title) < ($1.level, $1.skill.rawValue, $1.title) }

        sections = Dictionary(grouping: lessons, by: \.level)
            .sorted { $0.key < $1.key }
            .map { group in
                let (title, subtitle) = Self.heading(for: group.key, browsing: level)
                return Section(id: group.key.rawValue, title: title, subtitle: subtitle, rows: group.value.map { row($0) })
            }

        roadToC2Rows = level >= .c1 ? [] : catalogue
            .filter { $0.level == .c2 && (selectedSkill == nil || $0.skill == selectedSkill) }
            .map { row($0) }

        let done = lessons.filter { lesson in completions.contains { $0.lessonID == lesson.id } }.count
        progressText = lessons.isEmpty ? "No lessons for this choice yet" : "\(done) of \(lessons.count) done"
    }

    static func heading(for lessonLevel: CEFRLevel, browsing: CEFRLevel) -> (String, String) {
        if lessonLevel == .c2 {
            return ("Authentic British material (C2)",
                    "LearnEnglish stops at C1. Real BBC and Guardian programmes and articles at native speed, with your own follow-up questions.")
        }
        if lessonLevel == browsing {
            return ("Your level: \(lessonLevel.title)", "LearnEnglish lessons matched to where you are now.")
        }
        if lessonLevel > browsing {
            return ("Stretch: \(lessonLevel.title)", "One level up, to keep you moving towards C2.")
        }
        return ("Revision: \(lessonLevel.title)", "Lessons to keep sharp while you work with authentic material.")
    }
}

// MARK: - Answers and feedback

/// Display values for an answer check. Corrections always show the learner's own words.
public struct AnswerFeedbackViewModel: Equatable, Sendable {
    public struct CorrectionRow: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var kindTitle: String
        public var original: String
        public var suggestion: String
        public var explanation: String
    }

    public struct UpgradeRow: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var original: String
        public var upgrade: String
        public var example: String
    }

    public let rubricTitle: String
    public let isPositive: Bool
    public let comment: String
    public let sourceText: String
    public let checks: [String]
    public let corrections: [CorrectionRow]
    public let upgrades: [UpgradeRow]
    public let improvedAnswer: String?
    public let noCorrectionsText: String?

    public init(_ feedback: AnswerFeedback, focus: String) {
        rubricTitle = feedback.rubric.title
        isPositive = feedback.rubric >= .effective
        comment = feedback.comment
        sourceText = feedback.source.checkLabel
        var checks: [String] = []
        if let answered = feedback.answersTheQuestion {
            checks.append(answered ? "Answers the question" : "Doesn't quite answer the question")
        }
        if let used = feedback.usedFocus {
            checks.append(used ? "Uses \(focus)" : "Try to use \(focus)")
        }
        self.checks = checks
        corrections = feedback.corrections.map {
            CorrectionRow(id: $0.id, kindTitle: $0.kind.title, original: $0.original, suggestion: $0.suggestion, explanation: $0.explanation)
        }
        upgrades = feedback.upgrades.map { UpgradeRow(id: $0.id, original: $0.original, upgrade: $0.upgrade, example: $0.example) }
        improvedAnswer = feedback.improvedAnswer
        noCorrectionsText = feedback.source == .onDeviceModel && feedback.corrections.isEmpty
            ? "No grammar mistakes found. Nicely done." : nil
    }
}

/// One written (or typed) answer and its check.
@MainActor
@Observable
public final class AnswerViewModel {
    public let id: String
    public let prompt: String
    public let context: AnswerContext
    public var text = ""
    public private(set) var isChecking = false
    public private(set) var feedback: AnswerFeedbackViewModel?
    public private(set) var errorMessage: String?

    private let title: String
    private let checker: Preferred<any AnswerChecker>
    private let results: any PracticeResultRepository
    private let now: @Sendable () -> Date

    public init(id: String, title: String, context: AnswerContext, checker: Preferred<any AnswerChecker>,
                results: any PracticeResultRepository, now: @escaping @Sendable () -> Date) {
        self.id = id
        self.title = title
        self.prompt = context.prompt
        self.context = context
        self.checker = checker
        self.results = results
        self.now = now
    }

    public var wordCount: Int { SpeechMetricsCalculator.words(in: text).count }
    public var wordCountText: String { wordCount == 1 ? "1 word" : "\(wordCount) words" }
    public var canCheck: Bool { wordCount >= 3 && !isChecking }

    public func check() async {
        guard canCheck else { return }
        isChecking = true
        defer { isChecking = false }
        let answer = text
        let context = context
        do {
            let result = try await CoachingCalls.check(answer, context: context, with: checker)
            feedback = AnswerFeedbackViewModel(result, focus: context.focus)
            errorMessage = nil
            do {
                try await results.saveResult(PracticeResult(
                    date: now(), skill: .writing, level: context.level, kind: .lessonFollowUp,
                    rubric: result.rubric, source: result.source, title: title))
            } catch {
                errorMessage = "Your feedback is below, but it couldn't be saved to your progress: \(error.localizedDescription)"
            }
        } catch is CancellationError {
            return
        } catch {
            errorMessage = "Your answer couldn't be checked this time. Please try again."
        }
    }
}

// MARK: - Lesson detail

@MainActor
@Observable
public final class LessonDetailViewModel {
    public let lesson: ExternalLesson
    public let ratings = SelfRating.allCases
    public var isBrowserPresented = false
    public private(set) var level: CEFRLevel = .b1
    public private(set) var doneText: String?
    public private(set) var questions: [FollowUpQuestion] = []
    public private(set) var questionsLabel: String?
    public private(set) var isLoadingQuestions = false
    public private(set) var modelNotice: String?
    public private(set) var errorMessage: String?
    /// Answers typed for each question, kept while the screen is open.
    public private(set) var answers: [String: AnswerViewModel] = [:]

    private let dependencies: AppDependencies
    private var profile = LearningProfile.default
    private var completions: [LessonCompletion] = []

    public init(lesson: ExternalLesson, dependencies: AppDependencies) {
        self.lesson = lesson
        self.dependencies = dependencies
    }

    public var attribution: String { lesson.attribution }
    public var openTitle: String { lesson.source == LessonSources.learnEnglish ? "Open the lesson" : "Open on \(lesson.source)" }
    public var headerDetail: String { "\(lesson.level.title) · \(lesson.skill.title) · about \(lesson.minutes) minutes" }
    public var focusText: String { "Focus: \(lesson.focus)" }
    public var isDone: Bool { doneText != nil }
    public var ratingQuestion: String {
        lesson.level == .c2 ? "How much did you understand?" : "How did the exercises go?"
    }

    public func load() async {
        do {
            profile = try await dependencies.profiles.loadProfile()
            completions = try await dependencies.stores.lessons.completions().filter { $0.lessonID == lesson.id }
            errorMessage = nil
        } catch {
            errorMessage = "Your lesson progress couldn't be loaded: \(error.localizedDescription)"
        }
        level = profile.level(for: lesson.skill.languageSkill)
        doneText = LearnFormat.doneText(completions, calendar: dependencies.calendar)
        modelNotice = await dependencies.coaching.status.availability().learnNotice
        if questions.isEmpty { await loadQuestions() }
    }

    /// Asks for questions again. With Apple Intelligence they're new each time.
    public func loadQuestions() async {
        isLoadingQuestions = true
        defer { isLoadingQuestions = false }
        let lesson = lesson, level = level
        do {
            let fresh = try await CoachingCalls.questions(for: lesson, level: level, with: dependencies.coaching.followUps)
            questions = fresh
            questionsLabel = fresh.first?.source.questionsLabel
            // Built here, not while the view draws, and kept for questions that stay.
            var updated: [String: AnswerViewModel] = [:]
            for question in fresh { updated[question.id] = answers[question.id] ?? makeAnswer(for: question) }
            answers = updated
        } catch is CancellationError {
            return
        } catch {
            errorMessage = "Follow-up questions couldn't be loaded. Please try again."
        }
    }

    /// The typed answer for a question. Spoken questions can be typed too.
    public func answer(for question: FollowUpQuestion) -> AnswerViewModel {
        answers[question.id] ?? makeAnswer(for: question)
    }

    private func makeAnswer(for question: FollowUpQuestion) -> AnswerViewModel {
        var context = question.context
        context.mode = .written
        return AnswerViewModel(id: question.id, title: lesson.title, context: context,
                               checker: dependencies.coaching.answers, results: dependencies.stores.results,
                               now: dependencies.now)
    }

    /// A spoken question as a practice scenario, answered with the recorder.
    public func scenario(for question: FollowUpQuestion) -> Scenario {
        question.asScenario(lessonTitle: lesson.title)
    }

    /// Records that the learner finished the lesson on the source site.
    public func markDone(rating: SelfRating?) async {
        let completion = LessonCompletion(lessonID: lesson.id, date: dependencies.now(), rating: rating)
        do {
            try await dependencies.stores.lessons.saveCompletion(completion)
            completions.append(completion)
            doneText = LearnFormat.doneText(completions, calendar: dependencies.calendar)
            errorMessage = nil
        } catch {
            errorMessage = "This lesson couldn't be marked done: \(error.localizedDescription)"
            return
        }
        // A listening lesson at or above the working level counts towards the listening level.
        let workingLevel = profile.level(for: .listening)
        guard let rating, lesson.skill == .listening, lesson.level >= workingLevel else { return }
        do {
            try await dependencies.stores.results.saveResult(PracticeResult(
                date: completion.date, skill: .listening, level: workingLevel, kind: .listeningLesson,
                rubric: rating.rubric, source: .builtInRules, title: lesson.title))
        } catch {
            errorMessage = "Marked done, but your listening progress couldn't be saved: \(error.localizedDescription)"
        }
    }
}

// MARK: - C1 to C2 challenges

@MainActor
@Observable
public final class ChallengeViewModel {
    /// Nil means a surprise: any kind.
    public var selectedKind: ChallengeKind?
    public let kinds = ChallengeKind.allCases
    public private(set) var challenge: Scenario?
    public private(set) var answer: AnswerViewModel?
    public private(set) var sourceText: String?
    public private(set) var isGenerating = false
    public private(set) var modelNotice: String?
    public private(set) var errorMessage: String?
    /// The fixed challenges, always available to answer aloud.
    public let classics: [Scenario]

    private let dependencies: AppDependencies
    private var level: CEFRLevel = .b1

    public init(kind: ChallengeKind? = nil, dependencies: AppDependencies, classics: [Scenario] = ScenarioCatalogue.scenarios(in: .challenge)) {
        self.selectedKind = kind
        self.dependencies = dependencies
        self.classics = classics
    }

    public var title: String { selectedKind?.title ?? "C1 to C2 challenges" }
    public var summary: String {
        selectedKind?.summary ?? "Fresh tasks on nuance, idioms, tone and argument: what separates C1 from C2."
    }
    public var levelText: String? { challenge?.level.map { "Pitched at \($0.title)" } }

    public func load() async {
        level = (try? await dependencies.profiles.loadProfile())?.level(for: .speaking) ?? .b1
        modelNotice = await dependencies.coaching.status.availability().learnNotice
        if challenge == nil { await generate() }
    }

    public func generate() async {
        isGenerating = true
        defer { isGenerating = false }
        let request = ChallengeRequest(kind: selectedKind, level: level, seed: dependencies.randomSeed())
        do {
            let scenario = try await CoachingCalls.challenge(for: request, with: dependencies.coaching.challenges)
            challenge = scenario
            if case .generated(let source) = scenario.origin {
                sourceText = source == .onDeviceModel ? "New challenge from Apple Intelligence" : "From SpeakBetter's own challenges"
            }
            var context = scenario.answerContext
            context.mode = .written
            answer = AnswerViewModel(id: scenario.id, title: scenario.title, context: context,
                                     checker: dependencies.coaching.answers, results: dependencies.stores.results,
                                     now: dependencies.now)
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = "A new challenge couldn't be made. Please try again."
        }
    }
}
