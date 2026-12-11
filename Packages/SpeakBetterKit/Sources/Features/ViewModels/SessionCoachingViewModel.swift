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

    public init(storage: LearnerStorage, coaching: CoachingProviders, context: AppContext) {
        self.profiles = storage.profiles
        self.sessions = storage.sessions
        self.results = storage.progress.results
        self.coaching = coaching
        self.now = context.now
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
            state = .unavailable(Strings.Coaching.theresNoTranscriptThisTime)
            return
        }
        state = .working
        let profile = (try? await profiles.loadProfile()) ?? .default
        let level = scenario.level ?? profile.level(for: .speaking)
        let attempt = CoachingAttempt(report: report, scenario: scenario, text: transcript.text,
                                      level: level, profile: profile, run: thisRun)
        switch style {
        case .conversation: await coachConversation(attempt)
        case .languageCheck: await checkLanguage(attempt)
        case .none: break
        }
    }

    /// One finished recording being coached.
    private struct CoachingAttempt {
        let report: SessionReport
        let scenario: Scenario
        let text: String
        let level: CEFRLevel
        let profile: LearningProfile
        let run: UUID
    }

    private func coachConversation(_ attempt: CoachingAttempt) async {
        let feedback: ConversationFeedback
        do {
            feedback = try await coaching.conversation.run {
                try await $0.feedback(on: attempt.text, scenario: attempt.scenario, level: attempt.level)
            }
        } catch {
            feedback = RuleBasedConversationCoach.evaluate(transcript: attempt.text, level: attempt.level)
        }
        guard run == attempt.run else { return }
        conversationFeedback = feedback
        state = .conversation(ConversationPresentation(feedback))
        var session = PracticeSession(report: attempt.report)
        session.scenario = attempt.scenario
        session.conversationFeedback = feedback
        await save(session: session, result: PracticeResult(
            date: now(), skill: .speaking, level: attempt.profile.level(for: .speaking), kind: .conversation,
            rubric: feedback.rubric, source: feedback.source, title: attempt.scenario.title))
    }

    private func checkLanguage(_ attempt: CoachingAttempt) async {
        var context = attempt.scenario.answerContext
        context.level = attempt.level
        let answerContext = context
        let feedback: AnswerFeedback
        do {
            feedback = try await coaching.answers.run { try await $0.check(answer: attempt.text, context: answerContext) }
        } catch {
            state = .unavailable(Strings.Coaching.yourAnswerCouldntBeChecked)
            return
        }
        guard run == attempt.run else { return }
        state = .answer(AnswerPresentation(feedback, focus: context.focus))
        var session = PracticeSession(report: attempt.report)
        session.scenario = attempt.scenario
        let kind: PracticeKind = if case .lessonFollowUp = attempt.scenario.origin { .lessonFollowUp } else { .conversation }
        await save(session: session, result: PracticeResult(
            date: now(), skill: .speaking, level: attempt.profile.level(for: .speaking), kind: kind,
            rubric: feedback.rubric, source: feedback.source, title: attempt.scenario.title))
    }

    private func save(session: PracticeSession, result: PracticeResult) async {
        do {
            try await sessions.save(session)
            try await results.saveResult(result)
        } catch {
            saveError = Strings.Coaching.theFeedbackCouldntBeSaved(error.localizedDescription)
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
        ratingTitle = Strings.Coaching.keepingTheConversationGoing(feedback.rubric.title)
        ratingIsPositive = feedback.rubric >= .effective
        switch feedback.questionsAsked.count {
        case 0: questionsText = Strings.Coaching.noQuestionsBackToThem
        case 1: questionsText = Strings.Coaching.n1QuestionBack(feedback.questionsAsked.first ?? "")
        default: questionsText = Strings.Coaching.questionsBack(feedback.questionsAsked.count)
        }
        detailText = feedback.detailCount == 1 ? Strings.Coaching.n1SpecificDetail : Strings.Coaching.specificDetails(feedback.detailCount)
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
        case true?: Strings.Coaching.youUsed(focus)
        case false?: Strings.Coaching.tryToUseNextTime(focus)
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
        case .onDeviceModel: Strings.Coaching.feedbackByAppleIntelligenceOn
        case .builtInRules: Strings.Coaching.feedbackFromSpeakbettersBuiltIn
        }
    }
}
