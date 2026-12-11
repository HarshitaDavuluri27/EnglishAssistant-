import Foundation
import Observation
import Domain

/// Writing practice home: tasks at the learner's writing level and one level up,
/// a fresh task from Apple Intelligence when it's available, and recent attempts.
@MainActor
@Observable
public final class WritingHomeViewModel {
    public struct TaskRow: Identifiable, Equatable, Sendable {
        public var task: WritingTask
        public var id: String { task.id }
        public var title: String { task.title }
        public var prompt: String { task.prompt }
        /// For example "Email · B2 · 120–180 words".
        public var detail: String
        public var registerTitle: String
    }

    public struct Section: Identifiable, Equatable, Sendable {
        public var id: String
        public var title: String
        public var subtitle: String
        public var rows: [TaskRow]
    }

    public struct HistoryRow: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var title: String
        public var date: Date
        public var detail: String
        public var resultTitle: String?
        public var isRewrite: Bool
    }

    public let title = "Writing"
    public private(set) var level: CEFRLevel = .b1
    public private(set) var targetLevel: CEFRLevel = .c2
    public private(set) var sections: [Section] = []
    public private(set) var history: [HistoryRow] = []
    public private(set) var modelAvailability: LanguageModelAvailability = .unavailable
    public private(set) var isGenerating = false
    /// A task made by the on-device model, ready to open.
    public private(set) var generatedTask: WritingTask?
    public private(set) var errorMessage: String?

    private let profiles: any ProfileRepository
    private let writing: any WritingRepository
    private let coaching: CoachingProviders
    private let randomSeed: @Sendable () -> UInt64

    public init(profiles: any ProfileRepository, writing: any WritingRepository, coaching: CoachingProviders,
                randomSeed: @escaping @Sendable () -> UInt64) {
        self.profiles = profiles
        self.writing = writing
        self.coaching = coaching
        self.randomSeed = randomSeed
        sections = Self.sections(for: level)
    }

    public var levelText: String { "Your writing level: \(level.title). Goal: \(targetLevel.rawValue)." }

    /// What the feedback will cover on this iPhone, in plain words.
    public var feedbackNote: String { WritingCopy.feedbackNote(for: modelAvailability) }

    public var generatedRow: TaskRow? { generatedTask.map(Self.row) }

    public var canGenerateTask: Bool { modelAvailability.isAvailable && !isGenerating }

    public func load() async {
        do {
            let profile = try await profiles.loadProfile()
            level = profile.level(for: .writing)
            targetLevel = profile.targetLevel
            sections = Self.sections(for: level)
            history = try await writing.submissions(limit: 20).map(Self.historyRow)
            errorMessage = nil
        } catch {
            errorMessage = "Your writing couldn't be loaded: \(error.localizedDescription)"
        }
        modelAvailability = await coaching.status.availability()
    }

    /// Asks the on-device model for a new task, with a catalogue task if it can't.
    public func generateTask() async {
        guard !isGenerating else { return }
        isGenerating = true
        defer { isGenerating = false }
        let level = level, seed = randomSeed()
        do {
            generatedTask = try await coaching.writingTasks.run { @Sendable generator in try await generator.task(level: level, seed: seed) }
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = "A new task couldn't be made right now. Pick one below instead."
        }
    }

    public func clearGeneratedTask() { generatedTask = nil }

    static func sections(for level: CEFRLevel) -> [Section] {
        let tasks = WritingTaskCatalogue.tasks(for: level)
        let working = max(level, .b1)
        let atLevel = tasks.filter { $0.level == working }
        let stretch = tasks.filter { $0.level > working }
        var sections: [Section] = []
        if !atLevel.isEmpty {
            sections.append(Section(id: "level", title: "At your level", subtitle: working.title, rows: atLevel.map(row)))
        }
        if let next = stretch.first?.level {
            sections.append(Section(id: "stretch", title: "Stretch yourself", subtitle: "\(next.title): a step towards your goal", rows: stretch.map(row)))
        }
        return sections
    }

    static func row(_ task: WritingTask) -> TaskRow {
        TaskRow(task: task, detail: "\(task.genre.title) · \(task.level.rawValue) · \(task.lengthText)",
                registerTitle: WritingCopy.registerTitle(task.register))
    }

    static func historyRow(_ submission: WritingSubmission) -> HistoryRow {
        HistoryRow(id: submission.id, title: submission.task.title, date: submission.date,
                   detail: "\(submission.feedback?.wordCount ?? TextStatistics(text: submission.text).wordCount) words",
                   resultTitle: submission.feedback?.overall.title, isRewrite: submission.rewriteOf != nil)
    }
}

/// Writing wording shared by the writing screens.
enum WritingCopy {
    static func feedbackNote(for availability: LanguageModelAvailability) -> String {
        switch availability {
        case .available:
            "Apple Intelligence checks your grammar, vocabulary, tone and British phrasing, on your iPhone."
        case .notEnabled:
            "Turn on Apple Intelligence in Settings for grammar and phrasing feedback. Until then you'll get length, organisation and vocabulary checks."
        case .notReady:
            "Apple Intelligence is still getting ready. For now you'll get length, organisation and vocabulary checks."
        case .deviceNotEligible, .unavailable:
            "Grammar and phrasing feedback needs Apple Intelligence, which isn't available on this iPhone. You'll get length, organisation and vocabulary checks."
        }
    }

    static func registerTitle(_ register: Register) -> String {
        switch register {
        case .everyday: "Friendly"
        case .professional: "Workplace"
        case .formal: "Formal"
        }
    }

    static func sourceNote(_ source: FeedbackSource) -> String {
        switch source {
        case .onDeviceModel: "Checked by Apple Intelligence on your iPhone. It can be wrong, so trust your judgement too."
        case .builtInRules: "Checked with the app's built-in rules. Grammar and phrasing weren't checked: that needs Apple Intelligence."
        }
    }
}
