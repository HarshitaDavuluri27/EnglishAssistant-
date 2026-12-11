import Foundation
import Domain
#if canImport(FoundationModels)
import FoundationModels
#endif

// Apple's on-device language model (Foundation Models, iOS 26). Every adapter
// here checks availability first, returns raw "draft" values, and lets the Domain
// validators decide what to keep. If anything fails, callers fall back to the
// built-in rules, so the app works on every iPhone.

public struct FoundationModelsStatusService: LanguageModelStatusService {
    public init() {}

    public func availability() async -> LanguageModelAvailability {
        #if canImport(FoundationModels)
        switch SystemLanguageModel.default.availability {
        case .available:
            return .available
        case .unavailable(let reason):
            switch reason {
            case .deviceNotEligible: return .deviceNotEligible
            case .appleIntelligenceNotEnabled: return .notEnabled
            case .modelNotReady: return .notReady
            @unknown default: return .unavailable
            }
        @unknown default:
            return .unavailable
        }
        #else
        return .unavailable
        #endif
    }
}

#if canImport(FoundationModels)

/// Shared plumbing: availability check, a fresh session per request, error mapping.
struct OnDeviceModel: Sendable {
    static let britishStyle = """
    You are a friendly, encouraging British English coach for an adult learner who lives in the UK. \
    Use British spelling and everyday British expressions. Be specific and kind. Never invent words the learner didn't say.
    """

    func respond<Output: Generable>(instructions: String, prompt: String, generating type: Output.Type,
                                    temperature: Double? = nil) async throws -> Output {
        let status = await FoundationModelsStatusService().availability()
        guard status == .available else { throw LanguageModelError.unavailable(status) }
        let session = LanguageModelSession(instructions: Self.britishStyle + "\n" + instructions)
        do {
            let options = GenerationOptions(temperature: temperature)
            return try await session.respond(to: prompt, generating: type, options: options).content
        } catch let error as LanguageModelSession.GenerationError {
            switch error {
            case .exceededContextWindowSize: throw LanguageModelError.tooLong
            case .guardrailViolation: throw LanguageModelError.declined
            default: throw LanguageModelError.failed(error.localizedDescription)
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw LanguageModelError.failed(error.localizedDescription)
        }
    }

    static func levelLine(_ level: CEFRLevel) -> String {
        let goals = LevelDescriptors.stretchGoals(for: level).joined(separator: ", ")
        return "The learner's working level is \(level.rawValue) (\(level.name)). Pitch everything just above it. Stretch goals: \(goals)."
    }
}

// MARK: Scenarios

@Generable
struct GeneratedScenario {
    @Guide(description: "A short title of two to four words")
    var title: String
    @Guide(description: "The first thing the other person says to the learner, as natural spoken British English, ending with a question. One or two sentences.")
    var openingLine: String
    @Guide(description: "One sentence of advice on how to answer well at this level")
    var tip: String
    @Guide(description: "One sentence about a British social habit that matters here, or an empty string")
    var culturalNote: String
}

public struct FoundationModelsScenarioGenerator: ScenarioGenerator {
    private let model = OnDeviceModel()
    public init() {}

    public func scenario(for recipe: ScenarioRecipe) async throws -> Scenario {
        let prompt = """
        Write a small-talk scenario.
        Place: \(recipe.setting.place).
        The other person: \(recipe.setting.person).
        Topic: \(recipe.topic.name).
        \(OnDeviceModel.levelLine(recipe.level))
        Make the opening line sound like a real person in Britain, not a textbook.
        """
        let draft = try await model.respond(
            instructions: "You create realistic, original conversation openers for speaking practice.",
            prompt: prompt, generating: GeneratedScenario.self, temperature: 0.9)
        return try ScenarioDraft(title: draft.title, openingLine: draft.openingLine, tip: draft.tip, culturalNote: draft.culturalNote)
            .validated(for: recipe)
    }
}

// MARK: Conversation coaching

@Generable
struct GeneratedMoment {
    @Guide(description: "One of: deadEnd, noFollowUpQuestion, missedDetail")
    var issue: String
    @Guide(description: "The learner's exact words copied from the transcript, or an empty string if the issue is about something missing")
    var quote: String
    @Guide(description: "One plain sentence on why this matters in a conversation")
    var explanation: String
    @Guide(description: "A better way to say it, in natural British English, keeping the learner's meaning")
    var betterExample: String
}

@Generable
struct GeneratedConversationFeedback {
    @Guide(description: "1 needs practice, 2 developing, 3 effective, 4 strong: how well the answer keeps the conversation going and shows curiosity")
    var rubric: Int
    @Guide(description: "Up to three moments to improve")
    var moments: [GeneratedMoment]
    @Guide(description: "One or two specific things the learner did well")
    var strengths: [String]
    @Guide(description: "A complete better reply, two to four sentences, that answers with a detail and asks a follow-up question")
    var betterReply: String
    @Guide(description: "One short instruction for the next attempt")
    var retryFocus: String
}

public struct FoundationModelsConversationCoach: ConversationCoach {
    private let model = OnDeviceModel()
    public init() {}

    public func feedback(on transcript: String, scenario: Scenario, level: CEFRLevel) async throws -> ConversationFeedback {
        let prompt = """
        The other person said: "\(scenario.prompt)"
        \(scenario.setting.map { "Setting: \($0)" } ?? "")
        The learner replied (speech transcript): "\(transcript)"
        \(OnDeviceModel.levelLine(level))
        Judge whether the reply keeps the conversation alive. Flag closed answers that give nothing back (deadEnd), \
        no question back to the other person (noFollowUpQuestion), and missed chances to add a detail, story or opinion (missedDetail). \
        Quote the learner's exact words. Do not comment on pronunciation.
        """
        let draft = try await model.respond(
            instructions: "You coach conversational curiosity: answering with detail and asking good follow-up questions.",
            prompt: prompt, generating: GeneratedConversationFeedback.self)
        return ConversationDraft(
            rubric: draft.rubric,
            moments: draft.moments.map { .init(issue: $0.issue, quote: $0.quote, explanation: $0.explanation, betterExample: $0.betterExample) },
            strengths: draft.strengths, betterReply: draft.betterReply, retryFocus: draft.retryFocus
        ).validated(transcript: transcript, level: level)
    }
}

// MARK: Grammar and vocabulary

@Generable
struct GeneratedCorrection {
    @Guide(description: "The learner's exact words that need changing, copied from their text")
    var original: String
    @Guide(description: "The corrected or more natural version")
    var suggestion: String
    @Guide(description: "One short, plain explanation")
    var explanation: String
    @Guide(description: "One of: grammar, vocabulary, wordOrder, spelling, punctuation, register, naturalness")
    var kind: String
}

@Generable
struct GeneratedUpgrade {
    @Guide(description: "A plain word or phrase the learner used, copied exactly")
    var original: String
    @Guide(description: "A richer, higher-level alternative")
    var upgrade: String
    @Guide(description: "A short example sentence using the alternative")
    var example: String
}

@Generable
struct GeneratedAnswerCheck {
    @Guide(description: "True if the answer responds to the question")
    var answersTheQuestion: Bool
    @Guide(description: "True if the answer uses the target language")
    var usedFocus: Bool
    @Guide(description: "Up to five corrections")
    var corrections: [GeneratedCorrection]
    @Guide(description: "Up to three vocabulary upgrades")
    var upgrades: [GeneratedUpgrade]
    @Guide(description: "The whole answer rewritten in correct, natural British English, keeping the learner's meaning")
    var improvedAnswer: String
    @Guide(description: "Two sentences of encouraging feedback")
    var comment: String
    @Guide(description: "1 needs practice, 2 developing, 3 effective, 4 strong")
    var rubric: Int
}

public struct FoundationModelsAnswerChecker: AnswerChecker {
    private let model = OnDeviceModel()
    public init() {}

    public func check(answer: String, context: AnswerContext) async throws -> AnswerFeedback {
        let prompt = """
        Question: "\(context.prompt)"
        Target language: \(context.focus).
        The learner's \(context.mode == .spoken ? "spoken answer (speech transcript, so ignore punctuation)" : "written answer"): "\(answer)"
        \(OnDeviceModel.levelLine(context.level))
        Check grammar and vocabulary. Only correct real mistakes or clearly unnatural wording. Quote the learner's exact words.
        """
        let draft = try await model.respond(
            instructions: "You check a learner's answer for grammar, vocabulary and use of the target language.",
            prompt: prompt, generating: GeneratedAnswerCheck.self)
        return AnswerDraft(
            answersTheQuestion: draft.answersTheQuestion, usedFocus: draft.usedFocus,
            corrections: draft.corrections.map { .init(original: $0.original, suggestion: $0.suggestion, explanation: $0.explanation, kind: $0.kind) },
            upgrades: draft.upgrades.map { .init(original: $0.original, upgrade: $0.upgrade, example: $0.example) },
            improvedAnswer: draft.improvedAnswer, comment: draft.comment, rubric: draft.rubric
        ).validated(answer: answer)
    }
}

// MARK: Writing

@Generable
struct GeneratedWritingFeedback {
    @Guide(description: "1 to 4: how well the text does what the task asks")
    var task: Int
    @Guide(description: "1 to 4: paragraphs, logical order and linking")
    var organisation: Int
    @Guide(description: "1 to 4: range and accuracy of grammar")
    var grammar: Int
    @Guide(description: "1 to 4: range and precision of vocabulary")
    var vocabulary: Int
    @Guide(description: "Up to eight corrections")
    var corrections: [GeneratedCorrection]
    @Guide(description: "Up to five vocabulary upgrades towards C1 and C2")
    var upgrades: [GeneratedUpgrade]
    @Guide(description: "Two specific strengths")
    var strengths: [String]
    @Guide(description: "Two or three specific next steps")
    var nextSteps: [String]
    @Guide(description: "The learner's weakest paragraph rewritten at one level higher, keeping their ideas")
    var modelParagraph: String
}

public struct FoundationModelsWritingCoach: WritingCoach {
    private let model = OnDeviceModel()
    public init() {}

    public func feedback(on text: String, task: WritingTask, level: CEFRLevel) async throws -> WritingFeedback {
        let prompt = """
        Task (\(task.genre.title), \(task.lengthText), \(task.register.rawValue) register): \(task.prompt)
        Language to try: \(task.focus).
        \(OnDeviceModel.levelLine(level))
        The learner wrote:
        \(text)
        """
        let draft = try await model.respond(
            instructions: "You are an experienced examiner giving formative feedback on writing, aiming the learner towards C2.",
            prompt: prompt, generating: GeneratedWritingFeedback.self)
        return WritingDraft(
            task: draft.task, organisation: draft.organisation, grammar: draft.grammar, vocabulary: draft.vocabulary,
            corrections: draft.corrections.map { .init(original: $0.original, suggestion: $0.suggestion, explanation: $0.explanation, kind: $0.kind) },
            upgrades: draft.upgrades.map { .init(original: $0.original, upgrade: $0.upgrade, example: $0.example) },
            strengths: draft.strengths, nextSteps: draft.nextSteps, modelParagraph: draft.modelParagraph
        ).validated(text: text, task: task)
    }
}

@Generable
struct GeneratedWritingTask {
    @Guide(description: "A short title")
    var title: String
    @Guide(description: "The task instructions, two or three sentences, set in everyday or working life in Britain")
    var prompt: String
    @Guide(description: "One of: message, email, review, story, opinion, report, proposal, article")
    var genre: String
    @Guide(description: "The grammar or vocabulary to try, in a few words")
    var focus: String
}

public struct FoundationModelsWritingTaskGenerator: WritingTaskGenerator {
    private let model = OnDeviceModel()
    public init() {}

    public func task(level: CEFRLevel, seed: UInt64) async throws -> WritingTask {
        let draft = try await model.respond(
            instructions: "You set original, engaging writing tasks.",
            prompt: "Set one writing task. \(OnDeviceModel.levelLine(level)) Use a genre that suits the level.",
            generating: GeneratedWritingTask.self, temperature: 0.9)
        return try WritingTaskDraft(title: draft.title, prompt: draft.prompt, genre: draft.genre, focus: draft.focus)
            .validated(level: level, seed: seed)
    }
}

// MARK: Lesson follow-ups

@Generable
struct GeneratedFollowUp {
    @Guide(description: "An original question for the learner to answer, about their own life or opinions")
    var prompt: String
    @Guide(description: "spoken or written")
    var mode: String
}

@Generable
struct GeneratedFollowUps {
    @Guide(description: "Three questions: two spoken and one written")
    var questions: [GeneratedFollowUp]
}

public struct FoundationModelsFollowUpProvider: FollowUpQuestionProvider {
    private let model = OnDeviceModel()
    public init() {}

    public func questions(for lesson: ExternalLesson, level: CEFRLevel) async throws -> [FollowUpQuestion] {
        let prompt = """
        The learner has just done a lesson called "\(lesson.title)" (\(lesson.skill.title.lowercased())) about \(lesson.focus).
        \(OnDeviceModel.levelLine(level))
        Write three follow-up questions that make the learner use \(lesson.focus) to talk about their own life. \
        Don't refer to details of the lesson itself.
        """
        let draft = try await model.respond(
            instructions: "You write follow-up practice questions after a lesson.",
            prompt: prompt, generating: GeneratedFollowUps.self, temperature: 0.8)
        return try FollowUpDraft.validated(draft.questions.map { FollowUpDraft(prompt: $0.prompt, mode: $0.mode) }, lesson: lesson, level: level)
    }
}

#endif
