import Foundation
import Observation
import Domain

/// Coaching after a spoken answer. For conversations: dead ends, questions back,
/// detail and a better reply. For lesson questions and C1 to C2 challenges: grammar
/// and vocabulary. Runs after the measurements report, so the transcript is shown
/// straight away and coaching follows.
@MainActor
@Observable
public final class SessionCoachingViewModel {
    public enum State: Equatable, Sendable {
        /// Reading aloud or free speech: measurements only.
        case notNeeded
        case working
        case conversation(ConversationPresentation)
        case answer(AnswerPresentation)
        /// No transcript, so nothing to coach. Carries the reason.
        case unavailable(String)
    }

    public private(set) var state: State = .notNeeded
    /// The latest full feedback, for comparing with a retry.
    public private(set) var conversationFeedback: ConversationFeedback?
    public private(set) var saveError: String?

    private let profiles: any ProfileRepository
    private let sessions: any PracticeSessionRepository
    private let results: any PracticeResultRepository
    private let coaching: CoachingProviders
    private let now: @Sendable () -> Date
    private var run = UUID()

    public init(profiles: any ProfileRepository, sessions: any PracticeSessionRepository, results: any PracticeResultRepository,
                coaching: CoachingProviders, now: @escaping @Sendable () -> Date) {
        self.profiles = profiles
        self.sessions = sessions
        self.results = results
        self.coaching = coaching
        self.now = now
    }

    public var isWorking: Bool { state == .working }

    /// A better version of the whole reply, when there is one, to listen to and shadow.
    public var betterReply: String? {
        switch state {
        case .conversation(let p): p.betterReply
        case .answer(let p): p.improvedAnswer
        default: nil
        }
    }

    /// One thing to try on the next attempt.
    public var retryFocus: String? {
        if case .conversation(let p) = state { return p.retryFocus }
        return nil
    }

    public func reset() {
        run = UUID()
        state = .notNeeded
        saveError = nil
    }

    /// Coaches a finished attempt, then saves the feedback with the session and records a result.
    public func coach(_ report: SessionReport, scenario: Scenario) async {
        let thisRun = UUID()
        run = thisRun
        saveError = nil
        let style = scenario.coaching
        guard style != .none else { state = .notNeeded; return }
        guard let transcript = report.transcript, !transcript.isEmpty else {
            state = .unavailable("There's no transcript this time, so there's no coaching. Your recording is saved and you can replay it.")
            return
        }
        state = .working
        let profile = (try? await profiles.loadProfile()) ?? .default
        let level = scenario.level ?? profile.level(for: .speaking)
        let coaching = self.coaching
        let text = transcript.text

        switch style {
        case .conversation:
            let feedback: ConversationFeedback
            do {
                feedback = try await coaching.conversation.run { try await $0.feedback(on: text, scenario: scenario, level: level) }
            } catch {
                feedback = RuleBasedConversationCoach.evaluate(transcript: text, level: level)
            }
            guard run == thisRun else { return }
            conversationFeedback = feedback
            state = .conversation(ConversationPresentation(feedback))
            var session = PracticeSession(report: report)
            session.scenario = scenario
            session.conversationFeedback = feedback
            await save(session: session, result: PracticeResult(
                date: now(), skill: .speaking, level: profile.level(for: .speaking), kind: .conversation,
                rubric: feedback.rubric, source: feedback.source, title: scenario.title))
        case .languageCheck:
            var context = scenario.answerContext
            context.level = level
            let answerContext = context
            let feedback: AnswerFeedback
            do {
                feedback = try await coaching.answers.run { try await $0.check(answer: text, context: answerContext) }
            } catch {
                state = .unavailable("Your answer couldn't be checked this time. Your recording and transcript are saved.")
                return
            }
            guard run == thisRun else { return }
            state = .answer(AnswerPresentation(feedback, focus: context.focus))
            var session = PracticeSession(report: report)
            session.scenario = scenario
            let kind: PracticeKind = if case .lessonFollowUp = scenario.origin { .lessonFollowUp } else { .conversation }
            await save(session: session, result: PracticeResult(
                date: now(), skill: .speaking, level: profile.level(for: .speaking), kind: kind,
                rubric: feedback.rubric, source: feedback.source, title: scenario.title))
        case .none:
            break
        }
    }

    private func save(session: PracticeSession, result: PracticeResult) async {
        do {
            try await sessions.save(session)
            try await results.saveResult(result)
        } catch {
            saveError = "The feedback couldn't be saved: \(error.localizedDescription)"
        }
    }
}

// MARK: - Presentation

public struct ConversationPresentation: Equatable, Sendable {
    public struct Moment: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var title: String
        public var quote: String?
        public var explanation: String
        public var betterExample: String
    }

    public var ratingTitle: String
    public var ratingIsPositive: Bool
    public var questionsText: String
    public var detailText: String
    public var moments: [Moment]
    public var strengths: [String]
    public var betterReply: String?
    public var retryFocus: String
    public var sourceText: String

    public init(_ feedback: ConversationFeedback) {
        ratingTitle = "Keeping the conversation going: \(feedback.rubric.title)"
        ratingIsPositive = feedback.rubric >= .effective
        switch feedback.questionsAsked.count {
        case 0: questionsText = "No questions back to them"
        case 1: questionsText = "1 question back: \u{201C}\(feedback.questionsAsked[0])\u{201D}"
        default: questionsText = "\(feedback.questionsAsked.count) questions back"
        }
        detailText = feedback.detailCount == 1 ? "1 specific detail" : "\(feedback.detailCount) specific details"
        moments = feedback.moments.map {
            Moment(id: $0.id, title: $0.issue.title, quote: $0.quote, explanation: $0.explanation, betterExample: $0.betterExample)
        }
        strengths = feedback.strengths
        betterReply = feedback.betterReply
        retryFocus = feedback.retryFocus
        sourceText = SpeakBetterFeatures.sourceText(feedback.source)
    }
}

public struct AnswerPresentation: Equatable, Sendable {
    public struct CorrectionRow: Identifiable, Equatable, Sendable {
        public var id: UUID
        public var kind: String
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

    public var ratingTitle: String
    public var ratingIsPositive: Bool
    public var focusText: String?
    public var comment: String
    public var corrections: [CorrectionRow]
    public var upgrades: [UpgradeRow]
    public var improvedAnswer: String?
    public var sourceText: String

    public init(_ feedback: AnswerFeedback, focus: String) {
        ratingTitle = feedback.rubric.title
        ratingIsPositive = feedback.rubric >= .effective
        focusText = switch feedback.usedFocus {
        case true?: "You used \(focus)."
        case false?: "Try to use \(focus) next time."
        case nil: nil
        }
        comment = feedback.comment
        corrections = feedback.corrections.map {
            CorrectionRow(id: $0.id, kind: $0.kind.title, original: $0.original, suggestion: $0.suggestion, explanation: $0.explanation)
        }
        upgrades = feedback.upgrades.map { UpgradeRow(id: $0.id, original: $0.original, upgrade: $0.upgrade, example: $0.example) }
        improvedAnswer = feedback.improvedAnswer
        sourceText = SpeakBetterFeatures.sourceText(feedback.source)
    }
}

/// Namespace for small shared presentation helpers.
public enum SpeakBetterFeatures {
    public static func sourceText(_ source: FeedbackSource) -> String {
        switch source {
        case .onDeviceModel: "Feedback by Apple Intelligence on your iPhone, checked against what you actually said."
        case .builtInRules: "Feedback from SpeakBetter's built-in checks. Apple Intelligence adds more detail where it's available."
        }
    }
}
