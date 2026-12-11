import Foundation

// Writing practice: a task pitched at the learner's level, then feedback on
// grammar, vocabulary, organisation and task, and a rewrite to compare.

public enum WritingGenre: String, Codable, CaseIterable, Sendable {
    case message, email, review, story, opinion, report, proposal, article

    public var title: String {
        switch self {
        case .message: "Message"
        case .email: "Email"
        case .review: "Review"
        case .story: "Story"
        case .opinion: "Opinion"
        case .report: "Report"
        case .proposal: "Proposal"
        case .article: "Article"
        }
    }
}

public struct WritingTask: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var level: CEFRLevel
    public var genre: WritingGenre
    public var title: String
    public var prompt: String
    public var minimumWords: Int
    public var maximumWords: Int
    /// Language to try, for example "linking words such as however and although".
    public var focus: String
    public var register: Register
    public var origin: FeedbackSource

    public init(id: String, level: CEFRLevel, genre: WritingGenre, title: String, prompt: String, minimumWords: Int, maximumWords: Int,
                focus: String, register: Register, origin: FeedbackSource = .builtInRules) {
        self.id = id
        self.level = level
        self.genre = genre
        self.title = title
        self.prompt = prompt
        self.minimumWords = minimumWords
        self.maximumWords = maximumWords
        self.focus = focus
        self.register = register
        self.origin = origin
    }

    public var lengthText: String { "\(minimumWords)–\(maximumWords) words" }
}

/// Original writing tasks for every level from B1 to C2.
public enum WritingTaskCatalogue {
    public static let all: [WritingTask] = [
        WritingTask(id: "w.b1.thanks", level: .b1, genre: .message, title: "Thank a neighbour",
                    prompt: "Your neighbour looked after your plants while you were away. Write a message to thank them and invite them round for tea.",
                    minimumWords: 60, maximumWords: 100, focus: "polite phrases and the present perfect", register: .everyday),
        WritingTask(id: "w.b1.weekend", level: .b1, genre: .email, title: "Weekend news",
                    prompt: "Write an email to a friend in another country telling them about a recent weekend and asking about their news.",
                    minimumWords: 80, maximumWords: 120, focus: "past tenses and linking words such as then, after that and because", register: .everyday),
        WritingTask(id: "w.b1.review", level: .b1, genre: .review, title: "A café you like",
                    prompt: "Write a short review of a café or restaurant you know. Say what's good, what could be better and who would like it.",
                    minimumWords: 80, maximumWords: 120, focus: "adjectives and although or but for contrast", register: .everyday),
        WritingTask(id: "w.b1.complaint", level: .b1, genre: .email, title: "A late delivery",
                    prompt: "A parcel you ordered is a week late. Write to the shop explaining the problem and asking what they will do.",
                    minimumWords: 80, maximumWords: 120, focus: "polite requests such as could you and I would like", register: .professional),
        WritingTask(id: "w.b2.opinion", level: .b2, genre: .opinion, title: "Working from home",
                    prompt: "Is working from home better than working in an office? Give your opinion with reasons and examples.",
                    minimumWords: 150, maximumWords: 220, focus: "paragraphing, however, whereas and on the other hand", register: .professional),
        WritingTask(id: "w.b2.story", level: .b2, genre: .story, title: "A wrong turn",
                    prompt: "Write a story that begins: \"I knew I'd taken a wrong turn when…\"",
                    minimumWords: 150, maximumWords: 220, focus: "narrative tenses, including the past perfect", register: .everyday),
        WritingTask(id: "w.b2.manager", level: .b2, genre: .email, title: "Request time off",
                    prompt: "Write to your manager asking for a week off at a busy time, explaining why and how your work will be covered.",
                    minimumWords: 120, maximumWords: 180, focus: "softening phrases such as I was wondering whether", register: .professional),
        WritingTask(id: "w.b2.advice", level: .b2, genre: .message, title: "Moving to the UK",
                    prompt: "A friend is moving to the UK. Write them a message with advice about British habits that surprised you.",
                    minimumWords: 120, maximumWords: 180, focus: "advice with should, it's worth and if I were you", register: .everyday),
        WritingTask(id: "w.c1.report", level: .c1, genre: .report, title: "Improving the office",
                    prompt: "Your company wants ideas to make the office more welcoming. Write a short report with headings, findings and recommendations.",
                    minimumWords: 200, maximumWords: 280, focus: "formal register, passives and recommendations", register: .formal),
        WritingTask(id: "w.c1.essay", level: .c1, genre: .opinion, title: "Cities without cars",
                    prompt: "\"City centres should be car-free.\" Discuss both sides and give a reasoned conclusion.",
                    minimumWords: 220, maximumWords: 300, focus: "hedging, concession and cohesive devices", register: .formal),
        WritingTask(id: "w.c1.response", level: .c1, genre: .email, title: "Calm an unhappy customer",
                    prompt: "A long-standing customer is angry about a billing mistake. Write a reply that apologises, explains and keeps their trust.",
                    minimumWords: 180, maximumWords: 250, focus: "diplomatic language and tone", register: .professional),
        WritingTask(id: "w.c1.article", level: .c1, genre: .article, title: "What nobody tells you",
                    prompt: "Write an article for a blog: \"What nobody tells you about moving to Britain\". Make it lively and engaging.",
                    minimumWords: 220, maximumWords: 300, focus: "cleft sentences, rhetorical questions and idioms", register: .everyday),
        WritingTask(id: "w.c2.proposal", level: .c2, genre: .proposal, title: "Persuade the board",
                    prompt: "Write a proposal persuading a sceptical board to fund a mentoring scheme for new staff. Anticipate objections.",
                    minimumWords: 250, maximumWords: 350, focus: "persuasion, concession, precise vocabulary and inversion for emphasis", register: .formal),
        WritingTask(id: "w.c2.column", level: .c2, genre: .article, title: "A wry column",
                    prompt: "Write a newspaper-style column about the British obsession with the weather, with understatement and a light touch of irony.",
                    minimumWords: 250, maximumWords: 350, focus: "humour, irony and varied sentence rhythm", register: .everyday),
        WritingTask(id: "w.c2.review", level: .c2, genre: .review, title: "A critical review",
                    prompt: "Review a book, film or series that divided opinion. Weigh its strengths and flaws with nuance.",
                    minimumWords: 250, maximumWords: 350, focus: "precise evaluative language and balanced judgement", register: .formal),
        WritingTask(id: "w.c2.register", level: .c2, genre: .email, title: "Two versions",
                    prompt: "Explain a project delay twice: once to a close colleague in a quick message, then to a senior client in a formal email.",
                    minimumWords: 200, maximumWords: 300, focus: "shifting register for different readers", register: .professional),
    ]

    /// Tasks at the level, plus the next level up as stretch.
    public static func tasks(for level: CEFRLevel) -> [WritingTask] {
        let levels: Set<CEFRLevel> = [max(level, .b1), (level.next ?? level)]
        return all.filter { levels.contains($0.level) }
    }

    public static func task(id: String) -> WritingTask? {
        all.first { $0.id == id }
    }
}

// MARK: - Measured statistics

/// Plain counts from the text. No model needed and nothing guessed.
public struct TextStatistics: Equatable, Sendable {
    public var wordCount: Int
    public var sentenceCount: Int
    public var paragraphCount: Int
    public var averageSentenceLength: Double
    /// Different words divided by all words (0...1). Higher means more varied vocabulary.
    public var lexicalVariety: Double
    /// Linking words used, such as however and although.
    public var linkingWords: [String]
    /// Content words used three or more times.
    public var repeatedWords: [String]

    public static let linkers: [CEFRLevel: [String]] = [
        .b1: ["because", "but", "so", "also", "then", "after that", "first", "finally", "for example"],
        .b2: ["however", "although", "whereas", "on the other hand", "moreover", "as a result", "in addition", "despite", "therefore"],
        .c1: ["nevertheless", "furthermore", "consequently", "admittedly", "in contrast", "notwithstanding", "that said", "by contrast", "even so"],
    ]

    static let stopWords: Set<String> = [
        "the", "a", "an", "and", "or", "but", "to", "of", "in", "on", "at", "for", "with", "is", "are", "was", "were", "be", "been",
        "it", "i", "you", "he", "she", "we", "they", "my", "your", "our", "their", "this", "that", "these", "those", "as", "so",
        "have", "has", "had", "do", "did", "not", "if", "from", "by", "me", "him", "her", "us", "them", "will", "would", "can",
        "could", "there", "what", "which", "who", "when", "about", "all", "just", "very", "i'm", "it's", "its", "also", "more",
    ]

    public init(text: String) {
        let words = SpeechMetricsCalculator.words(in: text).map { $0.lowercased() }
        wordCount = words.count
        sentenceCount = max(ConversationSignals.split(text).count, wordCount > 0 ? 1 : 0)
        paragraphCount = text.components(separatedBy: "\n").count(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty })
        averageSentenceLength = sentenceCount > 0 ? Double(wordCount) / Double(sentenceCount) : 0
        lexicalVariety = wordCount > 0 ? Double(Set(words).count) / Double(wordCount) : 0
        let allLinkers = Self.linkers.values.flatMap { $0 }
        linkingWords = allLinkers.filter { QuoteMatcher.text(text, contains: $0) }.sorted()
        var counts: [String: Int] = [:]
        for word in words where !Self.stopWords.contains(word) && word.count > 2 { counts[word, default: 0] += 1 }
        repeatedWords = counts.filter { $0.value >= 3 }.keys.sorted()
    }

    /// Linkers from the level above the one given, which show stretch.
    public func advancedLinkers(above level: CEFRLevel) -> [String] {
        let higher = Self.linkers.filter { $0.key > level }.values.flatMap { $0 }
        return linkingWords.filter { higher.contains($0) }
    }
}

// MARK: - Feedback

public enum WritingCriterion: String, Codable, CaseIterable, Sendable {
    case task, organisation, grammar, vocabulary

    public var title: String {
        switch self {
        case .task: "Task"
        case .organisation: "Organisation"
        case .grammar: "Grammar"
        case .vocabulary: "Vocabulary"
        }
    }
}

public struct WritingFeedback: Codable, Equatable, Sendable {
    /// Nil for a criterion that couldn't be judged (grammar without the on-device model).
    public var scores: [WritingCriterion: RubricLevel]
    public var corrections: [Correction]
    public var upgrades: [VocabularyUpgrade]
    public var strengths: [String]
    public var nextSteps: [String]
    /// One improved paragraph to compare with the learner's own.
    public var modelParagraph: String?
    public var wordCount: Int
    public var source: FeedbackSource

    public init(scores: [WritingCriterion: RubricLevel], corrections: [Correction], upgrades: [VocabularyUpgrade], strengths: [String],
                nextSteps: [String], modelParagraph: String?, wordCount: Int, source: FeedbackSource) {
        self.scores = scores
        self.corrections = corrections
        self.upgrades = upgrades
        self.strengths = strengths
        self.nextSteps = nextSteps
        self.modelParagraph = modelParagraph
        self.wordCount = wordCount
        self.source = source
    }

    /// The average of the criteria that were judged.
    public var overall: RubricLevel {
        guard !scores.isEmpty else { return .developing }
        return RubricLevel(score: scores.values.map(\.score).reduce(0, +) / Double(scores.count))
    }
}

public protocol WritingCoach: Sendable {
    func feedback(on text: String, task: WritingTask, level: CEFRLevel) async throws -> WritingFeedback
}

/// Built-in writing feedback from the statistics alone. It can't check grammar and says so.
public struct RuleBasedWritingCoach: WritingCoach {
    public init() {}

    public func feedback(on text: String, task: WritingTask, level: CEFRLevel) async throws -> WritingFeedback {
        Self.evaluate(text: text, task: task, level: level)
    }

    /// How well the length fits the task, with the comment that goes with it.
    static func lengthScore(wordCount: Int, task: WritingTask) -> (score: RubricLevel, strength: String?, step: String?) {
        if wordCount < task.minimumWords / 2 {
            return (.needsPractice, nil, "Write more: the task asks for \(task.lengthText).")
        }
        if wordCount < task.minimumWords {
            return (.developing, nil, "Add a little more detail to reach \(task.minimumWords) words.")
        }
        if wordCount > Int(Double(task.maximumWords) * 1.3) {
            return (.developing, nil, "Try to be more concise: aim for \(task.lengthText).")
        }
        return (.effective, "Good length for the task.", nil)
    }

    public static func evaluate(text: String, task: WritingTask, level: CEFRLevel) -> WritingFeedback {
        let stats = TextStatistics(text: text)
        var strengths: [String] = []
        var steps: [String] = []

        let length = lengthScore(wordCount: stats.wordCount, task: task)
        let taskScore = length.score
        if let strength = length.strength { strengths.append(strength) }
        if let step = length.step { steps.append(step) }

        let organisation: RubricLevel
        let neededParagraphs = task.minimumWords >= 150 ? 3 : 1
        switch (stats.paragraphCount >= neededParagraphs, stats.linkingWords.count) {
        case (true, 4...): organisation = .strong; strengths.append("Well organised, with linking words such as \u{201C}\(stats.linkingWords[0])\u{201D}.")
        case (true, 2...3), (false, 4...): organisation = .effective
        case (true, _): organisation = .developing; steps.append("Connect your ideas with linking words such as however, although or as a result.")
        default: organisation = .needsPractice; steps.append("Split your writing into paragraphs, one main idea each.")
        }

        let vocabulary: RubricLevel
        let advanced = stats.advancedLinkers(above: level)
        switch (stats.lexicalVariety, stats.repeatedWords.count) {
        case (0.6..., 0): vocabulary = .strong
        case (0.5..., 0...1): vocabulary = .effective
        case (0.4..., _): vocabulary = .developing
        default: vocabulary = .needsPractice
        }
        if !advanced.isEmpty { strengths.append("You used higher-level linkers: \(advanced.joined(separator: ", ")).") }
        if !stats.repeatedWords.isEmpty {
            steps.append("You repeat \(stats.repeatedWords.prefix(3).map { "\u{201C}\($0)\u{201D}" }.joined(separator: ", ")). Try a synonym or a pronoun.")
        }
        steps.append("A detailed grammar check needs Apple Intelligence.")

        return WritingFeedback(scores: [.task: taskScore, .organisation: organisation, .vocabulary: vocabulary],
                               corrections: [], upgrades: [], strengths: strengths, nextSteps: steps, modelParagraph: nil,
                               wordCount: stats.wordCount, source: .builtInRules)
    }
}

/// Model output for writing feedback, before checking.
public struct WritingDraft: Equatable, Sendable {
    public var task: Int
    public var organisation: Int
    public var grammar: Int
    public var vocabulary: Int
    public var corrections: [CorrectionDraft]
    public var upgrades: [UpgradeDraft]
    public var strengths: [String]
    public var nextSteps: [String]
    public var modelParagraph: String

    public init(task: Int, organisation: Int, grammar: Int, vocabulary: Int, corrections: [CorrectionDraft], upgrades: [UpgradeDraft],
                strengths: [String], nextSteps: [String], modelParagraph: String) {
        self.task = task
        self.organisation = organisation
        self.grammar = grammar
        self.vocabulary = vocabulary
        self.corrections = corrections
        self.upgrades = upgrades
        self.strengths = strengths
        self.nextSteps = nextSteps
        self.modelParagraph = modelParagraph
    }

    /// Checks the model's view against what can be measured: corrections must quote the
    /// text, and a piece far below the length can't score well on the task.
    public func validated(text: String, task writingTask: WritingTask) -> WritingFeedback {
        func level(_ value: Int) -> RubricLevel { RubricLevel(rawValue: min(max(value, 1), 4)) ?? .developing }
        let stats = TextStatistics(text: text)
        var scores: [WritingCriterion: RubricLevel] = [
            .task: level(task), .organisation: level(organisation), .grammar: level(grammar), .vocabulary: level(vocabulary),
        ]
        if stats.wordCount < writingTask.minimumWords / 2 {
            scores[.task] = .needsPractice
        } else if stats.wordCount < writingTask.minimumWords { scores[.task] = min(scores[.task, default: .developing], .developing) }
        let corrections = FeedbackValidation.corrections(self.corrections, in: text, limit: 12)
        if corrections.count(where: { $0.kind == .grammar }) >= 5 { scores[.grammar] = min(scores[.grammar, default: .developing], .developing) }
        let clean: ([String]) -> [String] = { $0.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty } }
        let paragraph = modelParagraph.trimmingCharacters(in: .whitespacesAndNewlines)
        return WritingFeedback(scores: scores, corrections: corrections,
                               upgrades: FeedbackValidation.upgrades(upgrades, in: text, limit: 8),
                               strengths: Array(clean(strengths).prefix(3)), nextSteps: Array(clean(nextSteps).prefix(4)),
                               modelParagraph: paragraph.isEmpty ? nil : paragraph,
                               wordCount: stats.wordCount, source: .onDeviceModel)
    }
}

// MARK: - Task generation and storage

public protocol WritingTaskGenerator: Sendable {
    func task(level: CEFRLevel, seed: UInt64) async throws -> WritingTask
}

/// Picks a catalogue task at random for the level.
public struct CatalogueWritingTaskGenerator: WritingTaskGenerator {
    public init() {}

    public func task(level: CEFRLevel, seed: UInt64) async throws -> WritingTask {
        var random = SeededGenerator(seed: seed)
        let atLevel = WritingTaskCatalogue.all.filter { $0.level == max(level, .b1) }
        guard let task = (atLevel.isEmpty ? WritingTaskCatalogue.all : atLevel).randomElement(using: &random) else {
            throw CatalogueError.empty("writing tasks")
        }
        return task
    }
}

/// Model output for a writing task, before checking.
public struct WritingTaskDraft: Equatable, Sendable {
    public var title: String
    public var prompt: String
    public var genre: String
    public var focus: String

    public init(title: String, prompt: String, genre: String, focus: String) {
        self.title = title
        self.prompt = prompt
        self.genre = genre
        self.focus = focus
    }

    public func validated(level: CEFRLevel, seed: UInt64) throws -> WritingTask {
        let prompt = self.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard SpeechMetricsCalculator.words(in: prompt).count >= 8 else { throw LanguageModelError.invalidResponse }
        let range = Self.wordRange(for: level)
        let genre = WritingGenre(rawValue: self.genre.lowercased()) ?? .opinion
        let title = self.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let focus = self.focus.trimmingCharacters(in: .whitespacesAndNewlines)
        return WritingTask(id: "w.generated.\(seed)", level: level, genre: genre, title: title.isEmpty ? genre.title : String(title.prefix(40)),
                           prompt: prompt, minimumWords: range.lowerBound, maximumWords: range.upperBound,
                           focus: focus.isEmpty ? DescriptorsFocus.default(for: level) : focus,
                           register: genre == .proposal || genre == .report ? .formal : .everyday, origin: .onDeviceModel)
    }

    public static func wordRange(for level: CEFRLevel) -> ClosedRange<Int> {
        switch level {
        case .a1, .a2: 40...80
        case .b1: 80...120
        case .b2: 150...220
        case .c1: 200...280
        case .c2: 250...350
        }
    }
}

enum DescriptorsFocus {
    static func `default`(for level: CEFRLevel) -> String {
        LevelDescriptors.stretchGoals(for: level).prefix(2).joined(separator: " and ")
    }
}

/// One piece of writing and its feedback. A rewrite links back to the first attempt.
public struct WritingSubmission: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var date: Date
    public var task: WritingTask
    public var text: String
    public var feedback: WritingFeedback?
    /// The first attempt, when this is a rewrite.
    public var rewriteOf: UUID?

    public init(id: UUID = UUID(), date: Date, task: WritingTask, text: String, feedback: WritingFeedback?, rewriteOf: UUID? = nil) {
        self.id = id
        self.date = date
        self.task = task
        self.text = text
        self.feedback = feedback
        self.rewriteOf = rewriteOf
    }
}

public protocol WritingRepository: Sendable {
    func saveSubmission(_ submission: WritingSubmission) async throws
    /// Most recent first.
    func submissions(limit: Int) async throws -> [WritingSubmission]
}
