import Foundation
import Observation
import Domain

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

    private let storage: LearnerStorage
    private let coaching: CoachingProviders
    private let context: AppContext
    private var level: CEFRLevel = .b1

    public init(kind: ChallengeKind? = nil, storage: LearnerStorage, coaching: CoachingProviders, context: AppContext,
                classics: [Scenario] = ScenarioCatalogue.scenarios(in: .challenge)) {
        self.selectedKind = kind
        self.storage = storage
        self.coaching = coaching
        self.context = context
        self.classics = classics
    }

    public var title: String { selectedKind?.title ?? Strings.Learn.c1ToC2Challenges }
    public var summary: String {
        selectedKind?.summary ?? Strings.Learn.freshTasksOnNuanceIdioms
    }
    public var levelText: String? { challenge?.level.map { Strings.Learn.pitchedAt($0.title) } }

    public func load() async {
        level = (try? await storage.profiles.loadProfile())?.level(for: .speaking) ?? .b1
        modelNotice = await coaching.status.availability().learnNotice
        if challenge == nil { await generate() }
    }

    public func generate() async {
        isGenerating = true
        defer { isGenerating = false }
        let request = ChallengeRequest(kind: selectedKind, level: level, seed: context.randomSeed())
        do {
            let scenario = try await CoachingCalls.challenge(for: request, with: coaching.challenges)
            challenge = scenario
            if case .generated(let source) = scenario.origin {
                sourceText = source == .onDeviceModel ? Strings.Learn.newChallengeFromAppleIntelligence : Strings.Learn.fromSpeakbettersOwnChallenges
            }
            var context = scenario.answerContext
            context.mode = .written
            answer = AnswerViewModel(id: scenario.id, title: scenario.title, context: context,
                                     checker: coaching.answers, results: storage.progress.results,
                                     now: self.context.now)
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = Strings.Learn.aNewChallengeCouldntBe
        }
    }
}
