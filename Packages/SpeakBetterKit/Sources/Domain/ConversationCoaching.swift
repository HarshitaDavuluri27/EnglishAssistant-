import Foundation

// Conversation coaching: does the answer keep the conversation alive? The app
// measures what it can (questions asked, length, specific details) with plain
// rules, and lets the on-device model add judgement and a better reply. Quotes
// always come from the learner's own transcript.

public enum ConversationIssue: String, Codable, CaseIterable, Sendable {
    /// A closed answer that gives the other person nothing to pick up, such as "Yes, it was fine."
    case deadEnd
    /// No question back, so the other person has to carry the conversation.
    case noFollowUpQuestion
    /// A chance to add a detail, story or opinion was missed.
    case missedDetail

    public var title: String {
        switch self {
        case .deadEnd: "Dead end"
        case .noFollowUpQuestion: "No question back"
        case .missedDetail: "Missed detail"
        }
    }
}

/// One moment worth improving, with the learner's exact words and a better version.
public struct ConversationMoment: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var issue: ConversationIssue
    /// The learner's words, exactly as transcribed. Nil when the issue is about
    /// something missing from the whole answer (for example no question at all).
    public var quote: String?
    public var explanation: String
    public var betterExample: String

    public init(id: UUID = UUID(), issue: ConversationIssue, quote: String?, explanation: String, betterExample: String) {
        self.id = id
        self.issue = issue
        self.quote = quote
        self.explanation = explanation
        self.betterExample = betterExample
    }
}

public struct ConversationFeedback: Codable, Equatable, Sendable {
    /// Questions the learner asked, quoted from the transcript. Measured, not guessed.
    public var questionsAsked: [String]
    /// Specific details counted in the answer (names, numbers, reasons, stories).
    public var detailCount: Int
    public var wordCount: Int
    public var rubric: RubricLevel
    public var moments: [ConversationMoment]
    /// What went well, so feedback isn't only about faults.
    public var strengths: [String]
    /// A whole better reply to listen to and shadow.
    public var betterReply: String?
    /// One thing to try on the retry.
    public var retryFocus: String
    public var level: CEFRLevel
    public var source: FeedbackSource

    public init(questionsAsked: [String], detailCount: Int, wordCount: Int, rubric: RubricLevel, moments: [ConversationMoment],
                strengths: [String], betterReply: String?, retryFocus: String, level: CEFRLevel, source: FeedbackSource) {
        self.questionsAsked = questionsAsked
        self.detailCount = detailCount
        self.wordCount = wordCount
        self.rubric = rubric
        self.moments = moments
        self.strengths = strengths
        self.betterReply = betterReply
        self.retryFocus = retryFocus
        self.level = level
        self.source = source
    }
}

public protocol ConversationCoach: Sendable {
    func feedback(on transcript: String, scenario: Scenario, level: CEFRLevel) async throws -> ConversationFeedback
}

// MARK: - Measured signals

/// What plain rules can measure in a transcript. Deterministic and tested.
public struct ConversationSignals: Equatable, Sendable {
    public var sentences: [String]
    public var questions: [String]
    public var wordCount: Int
    public var detailCount: Int
    /// The opening, when it is a short closed answer such as "Yes, fine."
    public var closedOpening: String?

    static let questionStarters = [
        "what", "how", "where", "when", "why", "who", "which", "whose",
        "do you", "did you", "have you", "are you", "were you", "is it", "is that", "would you", "could you",
        "will you", "can you", "shall we", "fancy", "and you", "what about", "how about", "you know any",
    ]
    static let tagEndings = ["isn't it", "aren't you", "don't you", "didn't you", "wasn't it", "haven't you", "right", "innit", "yeah"]
    static let closedStarts = ["yes", "yeah", "yep", "no", "nope", "fine", "good", "okay", "ok", "not bad", "sure", "nothing much",
                               "not really", "it was fine", "it was good", "it was ok", "it was okay", "same", "alright", "all right"]
    static let detailWords: Set<String> = [
        "because", "so", "although", "though", "which", "actually", "especially", "since", "when", "while", "but",
        "first", "then", "afterwards", "eventually", "finally", "apparently", "honestly", "turned", "ended",
    ]

    public init(transcript: String) {
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        sentences = Self.split(text)
        questions = sentences.filter(Self.isQuestion)
        let words = SpeechMetricsCalculator.words(in: text)
        wordCount = words.count
        detailCount = Self.countDetails(in: sentences)
        if let first = sentences.first, Self.isClosed(first) {
            closedOpening = first
        } else {
            closedOpening = nil
        }
    }

    static func split(_ text: String) -> [String] {
        var result: [String] = []
        var current = ""
        for character in text {
            current.append(character)
            if ".?!".contains(character) {
                let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty, trimmed.count > 1 || result.isEmpty { result.append(trimmed) }
                current = ""
            }
        }
        let rest = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !rest.isEmpty { result.append(rest) }
        return result
    }

    static func isQuestion(_ sentence: String) -> Bool {
        if sentence.hasSuffix("?") { return true }
        let lower = QuoteMatcher.normalised(sentence)
        // Transcripts sometimes come without punctuation, so look at the words too.
        if questionStarters.contains(where: { lower == $0 || lower.hasPrefix($0 + " ") }) { return true }
        return tagEndings.contains { lower.hasSuffix(" " + $0) } && lower.split(separator: " ").count > 3
    }

    static func isClosed(_ sentence: String) -> Bool {
        let lower = QuoteMatcher.normalised(sentence)
        let wordCount = lower.split(separator: " ").count
        guard wordCount <= 5 else { return false }
        return closedStarts.contains { lower == $0 || lower.hasPrefix($0 + " ") }
    }

    static func countDetails(in sentences: [String]) -> Int {
        var count = 0
        for sentence in sentences {
            let words = sentence.split(whereSeparator: { $0 == " " }).map(String.init)
            for (index, raw) in words.enumerated() {
                let word = raw.trimmingCharacters(in: .punctuationCharacters)
                guard !word.isEmpty else { continue }
                if word.contains(where: \.isNumber) {
                    count += 1
                } else if index > 0, word != "I", word.first?.isUppercase == true, !word.hasPrefix("I'") {
                    count += 1 // A name or place: a specific detail.
                } else if detailWords.contains(word.lowercased()) {
                    count += 1
                }
            }
        }
        return count
    }
}

// MARK: - Rules

/// How much a good answer should say at each level. Higher levels expect more.
public struct ConversationExpectations: Equatable, Sendable {
    public var minimumWords: Int
    public var strongWords: Int
    public var strongDetails: Int

    public static func `for`(_ level: CEFRLevel) -> ConversationExpectations {
        switch level {
        case .a1, .a2: ConversationExpectations(minimumWords: 8, strongWords: 18, strongDetails: 1)
        case .b1: ConversationExpectations(minimumWords: 15, strongWords: 30, strongDetails: 2)
        case .b2: ConversationExpectations(minimumWords: 20, strongWords: 40, strongDetails: 3)
        case .c1, .c2: ConversationExpectations(minimumWords: 25, strongWords: 50, strongDetails: 4)
        }
    }
}

/// The built-in coach: plain rules, no model. Works on every iPhone.
public struct RuleBasedConversationCoach: ConversationCoach {
    public init() {}

    public func feedback(on transcript: String, scenario: Scenario, level: CEFRLevel) async throws -> ConversationFeedback {
        Self.evaluate(transcript: transcript, level: level)
    }

    public static func rubric(for signals: ConversationSignals, level: CEFRLevel) -> RubricLevel {
        let expect = ConversationExpectations.for(level)
        let asked = !signals.questions.isEmpty
        let enough = signals.wordCount >= expect.minimumWords
        if asked, signals.wordCount >= expect.strongWords, signals.detailCount >= expect.strongDetails { return .strong }
        if asked, enough { return .effective }
        if asked || (enough && signals.detailCount > 0) { return .developing }
        return .needsPractice
    }

    public static func evaluate(transcript: String, level: CEFRLevel) -> ConversationFeedback {
        let signals = ConversationSignals(transcript: transcript)
        let expect = ConversationExpectations.for(level)
        var moments: [ConversationMoment] = []
        var strengths: [String] = []

        if let closed = signals.closedOpening {
            let rest = signals.sentences.dropFirst()
            let explained = rest.contains { !ConversationSignals.isQuestion($0) }
            if !explained {
                moments.append(ConversationMoment(
                    issue: .deadEnd, quote: closed,
                    explanation: "A short answer on its own gives the other person nothing to pick up, so the conversation can stall.",
                    betterExample: "Keep your answer, then add what, where or who with, and one feeling or opinion."))
            } else {
                strengths.append("You opened with a quick answer and then explained. That's natural.")
            }
        }
        if signals.questions.isEmpty {
            moments.append(ConversationMoment(
                issue: .noFollowUpQuestion, quote: nil,
                explanation: "You didn't ask anything back, so the other person has to keep the conversation going alone.",
                betterExample: followUpExample(for: level)))
        } else {
            strengths.append("You asked a question back: \u{201C}\(signals.questions[0])\u{201D}")
        }
        if signals.wordCount < expect.minimumWords || signals.detailCount == 0 {
            moments.append(ConversationMoment(
                issue: .missedDetail, quote: nil,
                explanation: "One specific detail, such as a name, a place, a time or a reason, makes you easier to talk to.",
                betterExample: "Instead of \u{201C}It was nice\u{201D}, try \u{201C}It was lovely, actually. We found a little café by the river.\u{201D}"))
        } else if signals.detailCount >= expect.strongDetails {
            strengths.append("You gave specific details, which gives them something to ask about.")
        }

        return ConversationFeedback(
            questionsAsked: signals.questions,
            detailCount: signals.detailCount,
            wordCount: signals.wordCount,
            rubric: rubric(for: signals, level: level),
            moments: moments,
            strengths: strengths,
            betterReply: nil,
            retryFocus: retryFocus(for: moments, level: level),
            level: level,
            source: .builtInRules)
    }

    static func followUpExample(for level: CEFRLevel) -> String {
        switch level {
        case .a1, .a2, .b1: "How about you? Did you do anything nice?"
        case .b2: "What about you? Have you got anything planned?"
        case .c1, .c2: "Anyway, enough about me. What have you been up to?"
        }
    }

    static func retryFocus(for moments: [ConversationMoment], level: CEFRLevel) -> String {
        if moments.contains(where: { $0.issue == .deadEnd }) { return "Don't stop after the short answer: add a detail and a feeling." }
        if moments.contains(where: { $0.issue == .noFollowUpQuestion }) { return "End with a question that invites them to talk." }
        if moments.contains(where: { $0.issue == .missedDetail }) { return "Add one specific detail: a name, a place or a reason." }
        return LevelTips.conversationTip(for: level)
    }
}

// MARK: - Model output

/// What the on-device model returns for a conversation, before it is checked.
public struct ConversationDraft: Equatable, Sendable {
    public struct Moment: Equatable, Sendable {
        public var issue: String
        public var quote: String
        public var explanation: String
        public var betterExample: String

        public init(issue: String, quote: String, explanation: String, betterExample: String) {
            self.issue = issue
            self.quote = quote
            self.explanation = explanation
            self.betterExample = betterExample
        }
    }

    /// 1 (needs practice) to 4 (strong).
    public var rubric: Int
    public var moments: [Moment]
    public var strengths: [String]
    public var betterReply: String
    public var retryFocus: String

    public init(rubric: Int, moments: [Moment], strengths: [String], betterReply: String, retryFocus: String) {
        self.rubric = rubric
        self.moments = moments
        self.strengths = strengths
        self.betterReply = betterReply
        self.retryFocus = retryFocus
    }

    /// Keeps only what the transcript supports, and combines it with the measured signals:
    /// quotes must be the learner's words, "no question" can't be claimed when one was
    /// measured, and the grade can't be above Developing without a question back.
    public func validated(transcript: String, level: CEFRLevel) -> ConversationFeedback {
        let rules = RuleBasedConversationCoach.evaluate(transcript: transcript, level: level)
        let signals = ConversationSignals(transcript: transcript)
        var moments: [ConversationMoment] = []
        for draft in self.moments.prefix(4) {
            guard let issue = ConversationIssue(rawValue: draft.issue) else { continue }
            let example = draft.betterExample.trimmingCharacters(in: .whitespacesAndNewlines)
            let explanation = draft.explanation.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !example.isEmpty, !explanation.isEmpty else { continue }
            if issue == .noFollowUpQuestion, !signals.questions.isEmpty { continue }
            let quote = draft.quote.trimmingCharacters(in: .whitespacesAndNewlines)
            let keptQuote: String?
            if quote.isEmpty {
                guard issue != .deadEnd else { continue } // A dead end must point at the words.
                keptQuote = nil
            } else {
                guard QuoteMatcher.text(transcript, contains: quote) else { continue }
                keptQuote = quote
            }
            moments.append(ConversationMoment(issue: issue, quote: keptQuote, explanation: explanation, betterExample: example))
        }
        // The measured "no question" always shows, even if the model missed it.
        if signals.questions.isEmpty, !moments.contains(where: { $0.issue == .noFollowUpQuestion }),
           let measured = rules.moments.first(where: { $0.issue == .noFollowUpQuestion }) {
            moments.append(measured)
        }

        var grade = RubricLevel(rawValue: min(max(rubric, 1), 4)) ?? rules.rubric
        if signals.questions.isEmpty { grade = min(grade, .developing) }
        let reply = betterReply.trimmingCharacters(in: .whitespacesAndNewlines)
        let focus = retryFocus.trimmingCharacters(in: .whitespacesAndNewlines)
        let strengthList = strengths.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.prefix(3)

        return ConversationFeedback(
            questionsAsked: signals.questions,
            detailCount: signals.detailCount,
            wordCount: signals.wordCount,
            rubric: grade,
            moments: moments,
            strengths: strengthList.isEmpty ? rules.strengths : Array(strengthList),
            betterReply: reply.isEmpty ? nil : reply,
            retryFocus: focus.isEmpty ? rules.retryFocus : focus,
            level: level,
            source: .onDeviceModel)
    }
}
