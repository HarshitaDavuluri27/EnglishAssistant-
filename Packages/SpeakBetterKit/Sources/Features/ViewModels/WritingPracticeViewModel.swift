import Foundation
import Observation
import Domain

/// One writing task: write, get feedback, save what to learn, rewrite from memory,
/// then compare. Feedback comes from Apple Intelligence when it's available and
/// from the built-in rules otherwise.
@MainActor
@Observable
public final class WritingPracticeViewModel {
    public enum Phase: Equatable, Sendable {
        case writing, checking, feedback, rewriting, checkingRewrite, rewriteFeedback
    }

    public enum LengthStatus: Equatable, Sendable {
        case tooShort, withinRange, tooLong
    }

    /// Below this the feedback can't say anything useful.
    public static let minimumWordsToCheck = 10

    public let task: WritingTask
    /// The learner's working writing level; feedback is pitched just above it.
    public let level: CEFRLevel
    public var text = ""
    public var rewriteText = ""
    /// In the rewrite, corrections stay hidden unless the learner asks for them.
    public var showsHints = false
    public private(set) var phase: Phase = .writing
    public private(set) var feedback: WritingFeedbackViewModel?
    public private(set) var rewriteFeedback: WritingFeedbackViewModel?
    public private(set) var comparison: RewriteComparisonViewModel?
    public private(set) var savedIDs: Set<UUID> = []
    public private(set) var modelAvailability: LanguageModelAvailability = .unavailable
    public private(set) var errorMessage: String?

    private var firstFeedback: WritingFeedback?
    private var firstSubmissionID: UUID?
    private var firstText = ""
    private var work: Task<Void, Never>?

    private let coaching: CoachingProviders
    private let writing: any WritingRepository
    private let results: any PracticeResultRepository
    private let myEnglish: any MyEnglishRepository
    private let now: @Sendable () -> Date

    public init(task: WritingTask, level: CEFRLevel, storage: LearnerStorage, coaching: CoachingProviders, context: AppContext) {
        self.task = task
        self.level = level
        self.coaching = coaching
        self.writing = storage.progress.writing
        self.results = storage.progress.results
        self.myEnglish = storage.myEnglish
        self.now = context.now
    }

    // MARK: Presentation

    public var title: String { task.title }
    public var taskDetail: String { "\(task.genre.title) · \(WritingCopy.registerTitle(task.register)) · \(task.lengthText)" }
    public var focusText: String { Strings.WritingPractice.tryToUse(task.focus) }
    public var feedbackNote: String { WritingCopy.feedbackNote(for: modelAvailability) }

    public var isChecking: Bool { phase == .checking || phase == .checkingRewrite }
    public var isRewriting: Bool { phase == .rewriting || phase == .checkingRewrite || phase == .rewriteFeedback }

    /// The text being edited now: the first attempt, or the rewrite.
    private var currentText: String { isRewriting ? rewriteText : text }

    public var wordCount: Int { TextStatistics(text: currentText).wordCount }

    public var lengthStatus: LengthStatus {
        if wordCount < task.minimumWords { return .tooShort }
        if wordCount > task.maximumWords { return .tooLong }
        return .withinRange
    }

    public var wordCountText: String {
        let count = wordCount == 1 ? Strings.WritingPractice.n1Word : Strings.WritingPractice.words(wordCount)
        return switch lengthStatus {
        case .tooShort: Strings.WritingPractice.aimFor(count, task.lengthText)
        case .withinRange: Strings.WritingPractice.goodLength(count)
        case .tooLong: Strings.WritingPractice.aLittleLongAimFor(count, task.lengthText)
        }
    }

    public var canSubmit: Bool {
        !isChecking && (phase == .writing || phase == .rewriting) && wordCount >= Self.minimumWordsToCheck
    }

    public var submitTitle: String { isRewriting ? Strings.WritingPractice.checkMyRewrite : Strings.WritingPractice.checkMyWriting }

    public var statusText: String? {
        switch phase {
        case .checking, .checkingRewrite:
            modelAvailability.isAvailable ? Strings.WritingPractice.appleIntelligenceIsReadingYour : Strings.WritingPractice.checkingYourWriting
        default: nil
        }
    }

    /// Hints for the rewrite: the first feedback's corrections, shown only on request.
    public var hints: [WritingFeedbackViewModel.CorrectionRow] {
        showsHints ? (feedback?.corrections ?? []) : []
    }

    public func isSaved(_ id: UUID) -> Bool { savedIDs.contains(id) }

    // MARK: Actions

    public func load() async {
        modelAvailability = await coaching.status.availability()
    }

    public func submit() {
        guard canSubmit else { return }
        let rewriting = phase == .rewriting
        phase = rewriting ? .checkingRewrite : .checking
        errorMessage = nil
        let text = currentText
        work = Task { await self.check(text: text, rewriting: rewriting) }
    }

    /// Waits for a submitted check to finish. For tests and for callers that need the result.
    public func waitForCheck() async {
        await work?.value
    }

    public func startRewrite() {
        guard phase == .feedback else { return }
        rewriteText = firstText
        showsHints = false
        rewriteFeedback = nil
        comparison = nil
        phase = .rewriting
    }

    /// Back to the first feedback without keeping the rewrite.
    public func cancelRewrite() {
        guard phase == .rewriting else { return }
        phase = .feedback
    }

    /// Stops a check in progress and returns to editing.
    public func cancel() {
        work?.cancel()
        work = nil
        switch phase {
        case .checking: phase = .writing
        case .checkingRewrite: phase = .rewriting
        default: break
        }
    }

    public func saveCorrection(id: UUID) async {
        guard !savedIDs.contains(id), let correction = allCorrections.first(where: { $0.id == id }) else { return }
        await save(MyEnglishEntry(correction: correction, origin: .writing, context: task.title, savedAt: now()), sourceID: id)
    }

    public func saveUpgrade(id: UUID) async {
        guard !savedIDs.contains(id), let upgrade = allUpgrades.first(where: { $0.id == id }) else { return }
        await save(MyEnglishEntry(upgrade: upgrade, origin: .writing, context: task.title, savedAt: now()), sourceID: id)
    }

    /// Saves every correction and upgrade from the feedback on screen.
    public func saveAll() async {
        let shown = phase == .rewriteFeedback ? rewriteFeedbackValue : firstFeedback
        for correction in shown?.corrections ?? [] { await saveCorrection(id: correction.id) }
        for upgrade in shown?.upgrades ?? [] { await saveUpgrade(id: upgrade.id) }
    }

    // MARK: Private

    private var rewriteFeedbackValue: WritingFeedback?
    private var allCorrections: [Correction] { (firstFeedback?.corrections ?? []) + (rewriteFeedbackValue?.corrections ?? []) }
    private var allUpgrades: [VocabularyUpgrade] { (firstFeedback?.upgrades ?? []) + (rewriteFeedbackValue?.upgrades ?? []) }

    private func save(_ entry: MyEnglishEntry, sourceID: UUID) async {
        do {
            try await myEnglish.saveEntry(entry)
            savedIDs.insert(sourceID)
        } catch {
            errorMessage = Strings.WritingPractice.thisCouldntBeSavedTo(error.localizedDescription)
        }
    }

    private func check(text: String, rewriting: Bool) async {
        let task = task, level = level
        let result: WritingFeedback
        do {
            result = try await coaching.writing.run { @Sendable coach in try await coach.feedback(on: text, task: task, level: level) }
        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = Strings.WritingPractice.yourWritingCouldntBeChecked(error.localizedDescription)
            phase = rewriting ? .rewriting : .writing
            return
        }
        guard !Task.isCancelled else { return }

        let submission = WritingSubmission(date: now(), task: task, text: text, feedback: result,
                                           rewriteOf: rewriting ? firstSubmissionID : nil)
        do {
            try await writing.saveSubmission(submission)
            // A rewrite is assisted practice, so only first attempts count towards a level.
            if !rewriting {
                try await results.saveResult(PracticeResult(
                    date: submission.date, skill: .writing, level: level, kind: .writing,
                    rubric: result.overall, source: result.source, title: task.title))
            }
        } catch {
            errorMessage = Strings.WritingPractice.yourFeedbackIsBelowBut(error.localizedDescription)
        }

        let presented = WritingFeedbackViewModel(text: text, feedback: result, task: task)
        if rewriting {
            rewriteFeedbackValue = result
            rewriteFeedback = presented
            if let firstFeedback {
                comparison = RewriteComparisonViewModel(RewriteComparison(firstAttempt: firstText, firstFeedback: firstFeedback, rewrite: text))
            }
            phase = .rewriteFeedback
        } else {
            firstText = text
            firstFeedback = result
            firstSubmissionID = submission.id
            feedback = presented
            phase = .feedback
        }
    }
}
