import Foundation
import Domain
#if canImport(FoundationModels)
import FoundationModels

// Fresh C1 to C2 challenges from Apple's on-device model. The Domain validator
// decides what to keep; if anything fails, the built-in generator is used instead.

@Generable
struct GeneratedChallenge {
    @Guide(description: "A short title of two to four words")
    var title: String
    @Guide(description: "The task for the learner, two or three sentences, set in everyday or working life in Britain, asking them to speak or write about it")
    var task: String
    @Guide(description: "One sentence of advice on what a C2-level answer does")
    var tip: String
    @Guide(description: "Three to five short phrases a strong answer might use, such as idioms, hedges or formal expressions")
    var keyPhrases: [String]
}

public struct FoundationModelsChallengeGenerator: ChallengeGenerator {
    private let model = OnDeviceModel()
    public init() {}

    public func challenge(for request: ChallengeRequest) async throws -> Scenario {
        let kind = request.resolvedKind
        let prompt = """
        Write one original speaking or writing challenge that trains \(kind.focus).
        The kind of challenge: \(kind.title). \(kind.summary)
        \(OnDeviceModel.levelLine(request.targetLevel))
        Make the situation specific and realistic for an adult living and working in the UK. \
        Vary the topic: use this number for inspiration only, \(request.seed % 1000).
        """
        let draft = try await model.respond(
            instructions: "You set original, demanding challenges that take an advanced learner from C1 to C2.",
            prompt: prompt, generating: GeneratedChallenge.self, temperature: 0.9)
        return try ChallengeDraft(title: draft.title, task: draft.task, tip: draft.tip, keyPhrases: draft.keyPhrases)
            .validated(for: request)
    }
}

#endif
