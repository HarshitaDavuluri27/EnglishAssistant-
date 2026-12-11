import Foundation
import Observation
import Domain

/// View model for "Improve and repeat": a better version of what the learner said,
/// read aloud in a British voice, a recorded retry, and the two attempts side by side.
///
/// It coordinates only. The better wording comes from the coaching providers (the
/// on-device model when available, built-in rules otherwise) through `ShadowingScript`;
/// the retry is recorded by a child `PracticeSessionViewModel`; comparisons come from
/// `AttemptComparison` and `WordingMatch`; expressions are kept by `ExpressionRepository`.
@MainActor
@Observable
public final class ShadowingViewModel {
    public struct CorrectionRow: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var kindTitle: String
        public var original: String
        public var suggestion: String
        public var explanation: String
        public var isSaved: Bool
    }

    public private(set) var script: ShadowingScript?
    public private(set) var isPreparing = false
    public private(set) var hasBritishVoice = true
    /// The speed being read aloud, or nil when the voice is quiet.
    public private(set) var speakingRate: SpeakingRate?
    public private(set) var saveError: String?
    /// Coaching on the retry, for the comparison's conversation rows.
    public private(set) var retryFeedback: ConversationFeedback?
    /// The recorder for the retry. Its report is the second attempt.
    public let retry: PracticeSessionViewModel
    public let original: SessionReport
    public let scenario: Scenario

    private let dependencies: AppDependencies
    private var firstFeedback: ConversationFeedback?
    private var library: [SavedExpression] = []
    /// Expressions saved from this screen, whose use is recorded when the retry is done.
    private var savedHere: Set<UUID> = []
    private var processedRetryID: UUID?
    private var level: CEFRLevel = .b1
    private var locale = Locale(identifier: "en-GB")

    /// - Parameter feedback: coaching already given on the first attempt, so it isn't asked for twice.
    public init(original: SessionReport, scenario: Scenario, feedback: ConversationFeedback? = nil, dependencies: AppDependencies) {
        self.original = original
        self.scenario = scenario
        self.dependencies = dependencies
        self.firstFeedback = feedback
        self.retry = PracticeSessionViewModel(scenario: scenario, dependencies: dependencies)
    }

    // MARK: Presentation

    public var title: String { "Improve and repeat" }
    public var originalText: String { original.transcript?.text ?? "" }
    public var improvedText: String? { script?.improved }

    public var sourceNote: String? {
        guard let script else { return nil }
        switch script.source {
        case .onDeviceModel: return "Suggested by Apple Intelligence on this iPhone."
        case .builtInRules: return "Suggested by SpeakBetter's built-in British phrase list. With Apple Intelligence turned on, suggestions cover more of your grammar."
        }
    }

    public var unchangedNote: String? {
        guard script?.isUnchanged == true else { return nil }
        return "Nothing needed changing. Shadow your own words to practise rhythm and confidence."
    }

    public var voiceNote: String? {
        hasBritishVoice ? nil
            : "No British English voice is installed, so another English voice reads this. Add one in Settings > Accessibility > Spoken Content > Voices > English, then choose a UK voice."
    }

    public var shadowingTip: String {
        "Listen first, then say the better version out loud. Copy the rhythm and where the voice goes up and down. It doesn't need to be word-perfect."
    }

    public var corrections: [CorrectionRow] {
        (script?.corrections ?? []).map { correction in
            CorrectionRow(id: correction.id, kindTitle: correction.kind.title, original: correction.original,
                          suggestion: correction.suggestion, explanation: correction.explanation,
                          isSaved: ExpressionLibrary.contains(correction, in: library))
        }
    }

    public var showsSaveAll: Bool { corrections.filter { !$0.isSaved }.count > 1 }
    public var isSpeaking: Bool { speakingRate != nil }

    /// Set once the retry has a report. Changes with every new retry.
    public var retryReportID: UUID? { retry.shadowingReport?.id }

    public var comparison: AttemptComparisonViewModel? {
        guard let script, let second = retry.shadowingReport else { return nil }
        var rows = [AttemptComparison.wordingRow(first: original.transcript?.text, retry: second.transcript?.text, target: script.improved)]
        rows += AttemptComparison.rows(first: original, firstFeedback: firstFeedback, retry: second, retryFeedback: retryFeedback)
        let missed = second.transcript.map { WordingMatch(spoken: $0.text, target: script.improved).missedWords } ?? []
        return AttemptComparisonViewModel(
            firstText: originalText,
            retryText: second.transcript?.text,
            retryTranscriptionMessage: second.transcript == nil ? second.transcriptionIssue?.message : nil,
            rows: rows,
            missedWords: missed)
    }

    // MARK: Lifecycle

    public func onAppear() async {
        guard script == nil, !isPreparing else { return }
        isPreparing = true
        if let profile = try? await dependencies.profiles.loadProfile() {
            level = profile.level(for: .speaking)
            locale = profile.speechLocale
        }
        await retry.onAppear()
        hasBritishVoice = await dependencies.synthesis.hasVoice(for: locale)
        library = (try? await dependencies.stores.expressions.expressions()) ?? []

        let transcript = originalText
        let coached = await Self.coach(dependencies.coaching, transcript: transcript, scenario: scenario, level: level,
                                       existing: firstFeedback)
        firstFeedback = coached.conversation
        script = ShadowingScript.make(transcript: transcript, answer: coached.answer, conversation: coached.conversation)
        isPreparing = false
    }

    public func onDisappear() async {
        await stopListening()
        await retry.onDisappear()
    }

    // MARK: Listening

    public func listen(rate: SpeakingRate) async {
        guard let text = script?.improved else { return }
        await dependencies.playback.stop()
        speakingRate = rate
        await dependencies.synthesis.speak(text, locale: locale, rate: rate)
        if speakingRate == rate { speakingRate = nil }
    }

    public func stopListening() async {
        speakingRate = nil
        await dependencies.synthesis.stop()
    }

    public func playFirstAttempt() async {
        await stopListening()
        try? await dependencies.playback.play(original.audio)
    }

    public func playRetry() async {
        guard let second = retry.shadowingReport else { return }
        await stopListening()
        try? await dependencies.playback.play(second.audio)
    }

    // MARK: Recording the retry

    public func retryPressBegan() {
        speakingRate = nil
        let synthesis = dependencies.synthesis
        let playback = dependencies.playback
        Task {
            await synthesis.stop()
            await playback.stop()
        }
        retry.pressBegan()
    }

    public func retryPressEnded() { retry.pressEnded() }

    public func retryToggle() async {
        if !retry.isRecording { await stopListening() }
        await retry.toggleRecording()
    }

    public func recordAgain() {
        retryFeedback = nil
        retry.reset()
    }

    /// Runs once per retry report: coaches the retry and records the guided
    /// repetition of expressions saved on this screen.
    public func processRetry() async {
        guard let second = retry.shadowingReport, processedRetryID != second.id else { return }
        processedRetryID = second.id
        guard let text = second.transcript?.text, !text.isEmpty else { return }

        let coached = await Self.coach(dependencies.coaching, transcript: text, scenario: scenario, level: level,
                                       existing: nil, wantsAnswer: false)
        guard retry.shadowingReport?.id == second.id else { return }
        retryFeedback = coached.conversation

        for id in savedHere {
            guard var expression = library.first(where: { $0.id == id }) else { continue }
            expression.uses.append(ExpressionLibrary.use(of: expression, in: text, sessionID: second.id, date: dependencies.now()))
            await store(expression)
        }
    }

    // MARK: My English

    public func save(correctionID: UUID) async {
        guard let correction = script?.corrections.first(where: { $0.id == correctionID }),
              !ExpressionLibrary.contains(correction, in: library) else { return }
        let expression = ExpressionLibrary.expression(for: correction, existing: library)
        if await store(expression) { savedHere.insert(expression.id) }
    }

    public func saveAll() async {
        for row in corrections where !row.isSaved {
            await save(correctionID: row.id)
        }
    }

    @discardableResult
    private func store(_ expression: SavedExpression) async -> Bool {
        do {
            try await dependencies.stores.expressions.saveExpression(expression)
            library.removeAll { $0.id == expression.id }
            library.insert(expression, at: 0)
            saveError = nil
            return true
        } catch {
            saveError = "This couldn't be saved to My English: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: Coaching

    /// Runs off the main actor. Each provider falls back to the built-in rules; if
    /// even that fails the script is built from the phrasebook alone.
    nonisolated private static func coach(_ providers: CoachingProviders, transcript: String, scenario: Scenario, level: CEFRLevel,
                                          existing: ConversationFeedback?, wantsAnswer: Bool = true)
        async -> (answer: AnswerFeedback?, conversation: ConversationFeedback?) {
        guard !transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return (nil, existing) }
        let context = AnswerContext(prompt: scenario.prompt,
                                    focus: "natural, correct spoken British English that keeps the learner's meaning",
                                    focusKeywords: [], mode: .spoken, level: level)
        async let answer = answerFeedback(providers, transcript: transcript, context: context, enabled: wantsAnswer)
        async let conversation = conversationFeedback(providers, transcript: transcript, scenario: scenario, level: level,
                                                      existing: existing)
        return (await answer, await conversation)
    }

    nonisolated private static func answerFeedback(_ providers: CoachingProviders, transcript: String, context: AnswerContext,
                                                   enabled: Bool) async -> AnswerFeedback? {
        guard enabled else { return nil }
        return try? await providers.answers.run { checker in
            try await checker.check(answer: transcript, context: context)
        }
    }

    nonisolated private static func conversationFeedback(_ providers: CoachingProviders, transcript: String, scenario: Scenario,
                                                         level: CEFRLevel, existing: ConversationFeedback?) async -> ConversationFeedback? {
        if let existing { return existing }
        return try? await providers.conversation.run { coach in
            try await coach.feedback(on: transcript, scenario: scenario, level: level)
        }
    }
}

extension PracticeSessionViewModel {
    /// The finished attempt, when it has a transcript to improve.
    public var shadowingReport: SessionReport? {
        guard case .report(let report) = phase else { return nil }
        return report
    }

    /// True when the report has words to improve and repeat.
    public var canImproveAndRepeat: Bool {
        guard let transcript = shadowingReport?.transcript else { return false }
        return !transcript.isEmpty
    }
}

/// Ready-to-display before-and-after values.
public struct AttemptComparisonViewModel: Equatable, Sendable {
    public struct Row: Identifiable, Equatable, Sendable {
        public var title: String
        public var before: String
        public var after: String
        public var changeTitle: String
        public var changeSymbol: String
        public var isImprovement: Bool
        public var id: String { title }
    }

    public let firstText: String
    public let retryText: String?
    public let retryTranscriptionMessage: String?
    public let rows: [Row]
    public let summary: String
    /// Words from the better version that the retry left out, to listen for next time.
    public let missedWordsText: String?

    public init(firstText: String, retryText: String?, retryTranscriptionMessage: String?, rows: [ComparisonRow], missedWords: [String]) {
        self.firstText = firstText
        self.retryText = retryText
        self.retryTranscriptionMessage = retryTranscriptionMessage
        self.rows = rows.map {
            Row(title: $0.title, before: $0.before, after: $0.after,
                changeTitle: $0.change.title, changeSymbol: $0.change.symbolName, isImprovement: $0.change == .better)
        }
        let better = rows.filter { $0.change == .better }.count
        summary = switch better {
        case 0: "Every try builds the habit. Listen once more and have another go when you're ready."
        case 1: "One thing improved on your retry. Well done."
        default: "\(better) things improved on your retry. Well done."
        }
        let unique = missedWords.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        missedWordsText = unique.isEmpty ? nil : "Listen for: " + unique.prefix(8).joined(separator: ", ")
    }
}

extension ComparisonRow.Change {
    public var title: String {
        switch self {
        case .better: "Better"
        case .same: "Same"
        case .worse: "Not yet"
        case .unknown: "Not measured"
        }
    }

    /// Shape as well as colour, so the change reads without colour vision.
    public var symbolName: String {
        switch self {
        case .better: "arrow.up.circle.fill"
        case .same: "equal.circle"
        case .worse: "arrow.down.circle"
        case .unknown: "minus.circle"
        }
    }
}
