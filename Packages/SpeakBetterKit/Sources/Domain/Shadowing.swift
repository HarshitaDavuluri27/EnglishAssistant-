import Foundation

// Shadowing: after a practice turn the learner sees a better version of what they
// said, hears it in a British voice, says it again, and compares the two attempts.
// The on-device model writes the better version when it can; the phrasebook below
// is the built-in fallback that works on every iPhone.

// MARK: - My English storage

/// Where the learner's own expressions (from corrections) are kept.
public protocol ExpressionRepository: Sendable {
    /// Most recently saved or practised first.
    func expressions() async throws -> [SavedExpression]
    /// Inserts or replaces by id.
    func saveExpression(_ expression: SavedExpression) async throws
    func deleteExpression(id: UUID) async throws
}

public enum ExpressionLibrary {
    /// The expression to store for a correction: the existing one when the learner
    /// already saved the same better wording, so it is never listed twice.
    public static func expression(for correction: Correction, existing: [SavedExpression]) -> SavedExpression {
        let key = QuoteMatcher.normalised(correction.suggestion)
        if let match = existing.first(where: { QuoteMatcher.normalised($0.alternative) == key }) {
            return match
        }
        return SavedExpression(original: correction.original, alternative: correction.suggestion, explanation: correction.explanation)
    }

    /// True when the expression's better wording is already in the library.
    public static func contains(_ correction: Correction, in existing: [SavedExpression]) -> Bool {
        let key = QuoteMatcher.normalised(correction.suggestion)
        return existing.contains { QuoteMatcher.normalised($0.alternative) == key }
    }

    /// Repeating after the model voice is guided repetition, never evidence of mastery.
    /// It counts as correct when the retry contains the better wording.
    public static func use(of expression: SavedExpression, in retryTranscript: String, sessionID: UUID, date: Date) -> ExpressionUse {
        ExpressionUse(sessionID: sessionID, date: date, mode: .guidedRepetition,
                      wasCorrect: QuoteMatcher.text(retryTranscript, contains: expression.alternative))
    }
}

// MARK: - Built-in phrasebook

/// Common phrases that sound unnatural in Britain, with the usual British wording.
/// Matching is whole-word and ignores case. Used when the on-device model is not
/// available, and to catch British usage the model may leave alone.
public struct BritishPhrasebook: Sendable {
    public struct Entry: Equatable, Sendable {
        public var phrase: String
        public var better: String
        public var explanation: String
        public var kind: CorrectionKind

        public init(_ phrase: String, _ better: String, _ explanation: String, kind: CorrectionKind = .naturalness) {
            self.phrase = phrase
            self.better = better
            self.explanation = explanation
            self.kind = kind
        }
    }

    public var entries: [Entry]

    public init(entries: [Entry] = BritishPhrasebook.standard) {
        self.entries = entries
    }

    public static let standard: [Entry] = [
        Entry("I have a doubt", "I've got a question", "\u{201C}Doubt\u{201D} suggests you don't believe something. To ask, say \u{201C}question\u{201D}.", kind: .vocabulary),
        Entry("in an assumption", "under the impression", "The fixed phrase is \u{201C}under the impression that\u{2026}\u{201D}.", kind: .vocabulary),
        Entry("discussed about", "discussed", "\u{201C}Discuss\u{201D} takes a direct object, so leave out \u{201C}about\u{201D}.", kind: .grammar),
        Entry("discuss about", "discuss", "\u{201C}Discuss\u{201D} takes a direct object, so leave out \u{201C}about\u{201D}.", kind: .grammar),
        Entry("explain me", "explain to me", "You explain something to someone.", kind: .grammar),
        Entry("return back", "come back", "\u{201C}Return\u{201D} already means go or come back.", kind: .grammar),
        Entry("revert back", "get back", "In Britain \u{201C}revert\u{201D} means go back to an old state. To reply, say \u{201C}get back to you\u{201D}.", kind: .vocabulary),
        Entry("more better", "better", "\u{201C}Better\u{201D} is already the comparative.", kind: .grammar),
        Entry("didn't went", "didn't go", "After \u{201C}didn't\u{201D}, use the base form of the verb.", kind: .grammar),
        Entry("didn't saw", "didn't see", "After \u{201C}didn't\u{201D}, use the base form of the verb.", kind: .grammar),
        Entry("did you went", "did you go", "After \u{201C}did\u{201D}, use the base form of the verb.", kind: .grammar),
        Entry("I will check and tell you", "I'll have a look and get back to you", "A friendly, natural way to promise a reply at work."),
        Entry("do the needful", "do what's needed", "\u{201C}Do the needful\u{201D} sounds old-fashioned in Britain."),
        Entry("prepone", "bring forward", "\u{201C}Prepone\u{201D} isn't used in Britain. Say \u{201C}bring the meeting forward\u{201D}.", kind: .vocabulary),
        Entry("out of station", "away", "In Britain people say they're \u{201C}away\u{201D} or \u{201C}out of town\u{201D}.", kind: .vocabulary),
        Entry("cousin brother", "cousin", "In English \u{201C}cousin\u{201D} covers both men and women.", kind: .vocabulary),
        Entry("cousin sister", "cousin", "In English \u{201C}cousin\u{201D} covers both men and women.", kind: .vocabulary),
        Entry("same to same", "exactly the same", "The usual phrase is \u{201C}exactly the same\u{201D}.", kind: .vocabulary),
        Entry("what is your good name", "what's your name", "\u{201C}Good name\u{201D} isn't used in Britain. A simple \u{201C}What's your name?\u{201D} is polite.", kind: .vocabulary),
        Entry("today morning", "this morning", "Say \u{201C}this morning\u{201D}, \u{201C}this evening\u{201D}.", kind: .vocabulary),
        Entry("today evening", "this evening", "Say \u{201C}this morning\u{201D}, \u{201C}this evening\u{201D}.", kind: .vocabulary),
        Entry("yesterday night", "last night", "The usual phrase is \u{201C}last night\u{201D}.", kind: .vocabulary),
        Entry("passed out of college", "graduated from college", "In Britain \u{201C}passed out\u{201D} means fainted.", kind: .vocabulary),
        Entry("passed out from", "graduated from", "In Britain \u{201C}passed out\u{201D} means fainted.", kind: .vocabulary),
        Entry("on the weekend", "at the weekend", "British English says \u{201C}at the weekend\u{201D}."),
        Entry("on weekend", "at the weekend", "British English says \u{201C}at the weekend\u{201D}."),
        Entry("in the weekend", "at the weekend", "British English says \u{201C}at the weekend\u{201D}."),
        Entry("on vacation", "on holiday", "In Britain a vacation is \u{201C}a holiday\u{201D}."),
        Entry("gas station", "petrol station", "In Britain it's a \u{201C}petrol station\u{201D}."),
        Entry("cell phone", "mobile", "In Britain people say \u{201C}mobile\u{201D} or \u{201C}phone\u{201D}."),
    ]

    /// Corrections for every phrase found in the text, quoting the learner's own words.
    public func corrections(in text: String) -> [Correction] {
        entries.compactMap { entry in
            guard let range = Self.range(of: entry.phrase, in: text) else { return nil }
            return Correction(original: String(text[range]), suggestion: entry.better, explanation: entry.explanation, kind: entry.kind)
        }
    }

    /// The text with every phrase replaced and natural spoken contractions applied.
    public func improve(_ text: String) -> String {
        var result = text
        for entry in entries {
            while let range = Self.range(of: entry.phrase, in: result) {
                result.replaceSubrange(range, with: Self.matchingCase(entry.better, like: result[range]))
            }
        }
        return Self.contract(result)
    }

    /// Short forms sound relaxed in speech. A form at the end of a clause ("Yes, I am.") stays full.
    static let contractions: [(String, String)] = [
        ("I am", "I'm"), ("I will", "I'll"), ("I have been", "I've been"), ("it is", "it's"), ("that is", "that's"),
        ("do not", "don't"), ("did not", "didn't"), ("does not", "doesn't"), ("was not", "wasn't"),
        ("is not", "isn't"), ("cannot", "can't"), ("we are", "we're"), ("they are", "they're"), ("you are", "you're"),
    ]

    static func contract(_ text: String) -> String {
        var result = text
        for (full, short) in contractions {
            let pattern = "\\b" + NSRegularExpression.escapedPattern(for: full) + "\\b(?!\\s*[.,!?;:]|\\s*$)"
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { continue }
            var searchStart = result.startIndex
            while searchStart < result.endIndex,
                  let match = regex.firstMatch(in: result, range: NSRange(searchStart..<result.endIndex, in: result)),
                  let range = Range(match.range, in: result) {
                let replacement = matchingCase(short, like: result[range])
                result.replaceSubrange(range, with: replacement)
                searchStart = result.index(range.lowerBound, offsetBy: replacement.count)
            }
        }
        return result
    }

    static func range(of phrase: String, in text: String) -> Range<String.Index>? {
        let normalisedApostrophes = NSRegularExpression.escapedPattern(for: phrase).replacingOccurrences(of: "'", with: "['\u{2019}]")
        guard let regex = try? NSRegularExpression(pattern: "\\b" + normalisedApostrophes + "\\b", options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
        else { return nil }
        return Range(match.range, in: text)
    }

    /// Keeps a capital letter at the start of a sentence.
    static func matchingCase(_ replacement: String, like original: Substring) -> String {
        guard let first = original.first, first.isUppercase, let r = replacement.first else { return replacement }
        return r.uppercased() + replacement.dropFirst()
    }
}

// MARK: - The script to shadow

/// What the learner said, a better version to listen to and repeat, and the
/// phrases that changed.
public struct ShadowingScript: Equatable, Sendable {
    public var original: String
    public var improved: String
    public var corrections: [Correction]
    public var source: FeedbackSource

    public init(original: String, improved: String, corrections: [Correction], source: FeedbackSource) {
        self.original = original
        self.improved = improved
        self.corrections = corrections
        self.source = source
    }

    /// True when there was nothing to change: the learner shadows their own words.
    public var isUnchanged: Bool { QuoteMatcher.normalised(original) == QuoteMatcher.normalised(improved) }

    /// Builds the script from whatever coaching was available, best first:
    /// the model's corrected answer (keeps the learner's meaning), then the model's
    /// better reply, then the built-in phrasebook with a question back added when
    /// the learner didn't ask one.
    public static func make(transcript: String, answer: AnswerFeedback?, conversation: ConversationFeedback?,
                            phrasebook: BritishPhrasebook = BritishPhrasebook(), correctionLimit: Int = 6) -> ShadowingScript {
        let original = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        var improved: String?
        var source = FeedbackSource.builtInRules

        if answer?.source == .onDeviceModel, let text = answer?.improvedAnswer, !text.isEmpty {
            improved = text
            source = .onDeviceModel
        } else if conversation?.source == .onDeviceModel, let text = conversation?.betterReply, !text.isEmpty {
            improved = text
            source = .onDeviceModel
        }

        let script: String
        if let improved {
            // The model may leave American or Indian English usage alone; the phrasebook catches it.
            script = phrasebook.improve(improved)
        } else {
            var text = phrasebook.improve(original)
            if conversation?.questionsAsked.isEmpty == true,
               let question = conversation?.moments.first(where: { $0.issue == .noFollowUpQuestion })?.betterExample {
                text = Self.joined(text, question)
            }
            script = text
        }

        var corrections: [Correction] = []
        var seen = Set<String>()
        func add(_ correction: Correction) {
            let key = QuoteMatcher.normalised(correction.suggestion)
            guard !key.isEmpty, seen.insert(key).inserted else { return }
            corrections.append(correction)
        }
        answer?.corrections.forEach(add)
        let modelCoached = conversation?.source == .onDeviceModel
        conversation?.moments.forEach { moment in
            // Only moments that quote the learner's words are phrase-level corrections.
            // The built-in dead-end advice is general, not a phrase to save.
            guard let quote = moment.quote, moment.issue != .deadEnd || modelCoached else { return }
            add(Correction(original: quote, suggestion: moment.betterExample, explanation: moment.explanation, kind: .naturalness))
        }
        phrasebook.corrections(in: original).forEach(add)

        return ShadowingScript(original: original, improved: script, corrections: Array(corrections.prefix(correctionLimit)), source: source)
    }

    static func joined(_ text: String, _ addition: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return addition }
        let ending = trimmed.last.map { ".?!".contains($0) } == true ? "" : "."
        return trimmed + ending + " " + addition
    }
}

// MARK: - How closely a retry follows the script

/// How many of the target's words the learner said, in order. Extra words and
/// fillers don't count against them; missed words are listed.
public struct WordingMatch: Equatable, Sendable {
    public var matchedWords: Int
    public var targetWords: Int
    public var missedWords: [String]

    public init(spoken: String, target: String) {
        let said = SpeechMetricsCalculator.words(in: spoken)
        let goal = SpeechMetricsCalculator.words(in: target)
        let matched = Self.matchedTargetIndices(said: said, goal: goal)
        matchedWords = matched.count
        targetWords = goal.count
        missedWords = goal.indices.filter { !matched.contains($0) }.map { goal[$0] }
    }

    /// 0 to 100.
    public var percent: Int {
        guard targetWords > 0 else { return 0 }
        return Int((Double(matchedWords) / Double(targetWords) * 100).rounded())
    }

    /// Longest common subsequence, returning which target words were matched.
    static func matchedTargetIndices(said: [String], goal: [String]) -> Set<Int> {
        guard !said.isEmpty, !goal.isEmpty else { return [] }
        var table = Array(repeating: Array(repeating: 0, count: goal.count + 1), count: said.count + 1)
        for i in stride(from: said.count - 1, through: 0, by: -1) {
            for j in stride(from: goal.count - 1, through: 0, by: -1) {
                table[i][j] = said[i] == goal[j] ? table[i + 1][j + 1] + 1 : max(table[i + 1][j], table[i][j + 1])
            }
        }
        var matched = Set<Int>()
        var i = 0, j = 0
        while i < said.count, j < goal.count {
            if said[i] == goal[j] {
                matched.insert(j)
                i += 1
                j += 1
            } else if table[i + 1][j] >= table[i][j + 1] {
                i += 1
            } else {
                j += 1
            }
        }
        return matched
    }
}

extension AttemptComparison {
    /// The wording row: how much of the better version each attempt contained.
    public static func wordingRow(first: String?, retry: String?, target: String) -> ComparisonRow {
        let before = first.map { WordingMatch(spoken: $0, target: target).percent }
        let after = retry.map { WordingMatch(spoken: $0, target: target).percent }
        let change: ComparisonRow.Change = switch (before, after) {
        case let (b?, a?) where a > b: .better
        case let (b?, a?) where a < b: .worse
        case (_?, _?): .same
        default: .unknown
        }
        return ComparisonRow(title: "Matches the better version",
                             before: before.map { "\($0)%" } ?? "–",
                             after: after.map { "\($0)%" } ?? "–",
                             change: change)
    }
}
