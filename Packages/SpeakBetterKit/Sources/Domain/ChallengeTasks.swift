import Foundation

// C1 to C2 challenges. LearnEnglish stops at C1, so the last step to C2 comes from
// fresh tasks on the things that separate C1 from C2: nuance, idioms, register and
// argument. Each task is a `.challenge` scenario, so it can be answered aloud in a
// practice session or in writing, and is checked against its focus language.

public enum ChallengeKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case nuance, idioms, register, debate

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .nuance: "Shades of meaning"
        case .idioms: "Idioms in context"
        case .register: "Change the tone"
        case .debate: "Argue and concede"
        }
    }

    public var summary: String {
        switch self {
        case .nuance: "Pick the precise word, soften or sharpen a point, and say what you really mean."
        case .idioms: "Use British idioms naturally, only where they fit."
        case .register: "Say the same thing to a friend, a colleague and a client."
        case .debate: "Make a case, hedge it, and answer the strongest point against you."
        }
    }

    public var symbolName: String {
        switch self {
        case .nuance: "slider.horizontal.3"
        case .idioms: "quote.bubble"
        case .register: "person.2.wave.2"
        case .debate: "scale.3d"
        }
    }

    /// The language an answer should show. Used by the answer check.
    public var focus: String {
        switch self {
        case .nuance: "precise, nuanced vocabulary and softening"
        case .idioms: "natural British idioms used in context"
        case .register: "shifting register between informal and formal"
        case .debate: "balanced argument with hedging and concession"
        }
    }

    /// Words that show the focus was used, for the built-in check when no model is available.
    public var defaultKeywords: [String] {
        switch self {
        case .nuance: ["to be fair", "slightly", "rather", "somewhat", "not entirely", "didn't quite", "admittedly"]
        case .idioms: ["the last straw", "back to square one", "on the same page", "a blessing in disguise", "bite the bullet", "in the nick of time"]
        case .register: ["I'm afraid", "unfortunately", "apologies", "running late", "held up", "I'd appreciate"]
        case .debate: ["arguably", "that said", "whereas", "on balance", "it could be argued", "admittedly"]
        }
    }

    public var tip: String {
        switch self {
        case .nuance: "Choose one exact word over two vague ones, and use softeners such as \u{201C}slightly\u{201D} or \u{201C}not entirely\u{201D}."
        case .idioms: "Two idioms used well beat five forced ones. Make sure the situation really fits the idiom."
        case .register: "Keep the facts the same. Change the vocabulary, the length and how direct you are."
        case .debate: "State your view, concede a fair point (\u{201C}admittedly…\u{201D}), then explain why you still hold it."
        }
    }

    /// Debate and idioms sit at C2; nuance and register start at C1.
    public var level: CEFRLevel {
        switch self {
        case .nuance, .register: .c1
        case .idioms, .debate: .c2
        }
    }

    public var suggestedSeconds: Int {
        switch self {
        case .nuance, .idioms: 75
        case .register, .debate: 120
        }
    }
}

/// Original situations the built-in generator mixes, so tasks vary without a model.
public enum ChallengeIngredients {
    public static func situations(for kind: ChallengeKind) -> [(title: String, task: String)] {
        switch kind {
        case .nuance:
            [
                ("The honest review", "A friend lent you a novel they adore. You found it clever but slow. Tell them what you thought, honestly and kindly."),
                ("Not quite a no", "Your manager asks if you can take on another project. You could, but it would hurt your current work. Reply without a flat no."),
                ("Mixed feelings", "Describe a city you've visited that you liked and disliked in equal measure, using precise words for each feeling."),
                ("Feedback with care", "A colleague's presentation had strong data but a confusing structure. Give them feedback they'll actually use."),
                ("The slightly awkward dinner", "Tell a friend about a dinner party that was pleasant enough but a bit awkward, without being unkind about the host."),
                ("Shades of tired", "Explain the difference between being tired, drained, run-down and burnt out, with an example of each from working life."),
            ]
        case .idioms:
            [
                ("A close call", "Tell the story of a deadline you only just met. Use two or three idioms where they naturally fit."),
                ("Starting over", "Describe a plan that fell apart and had to start again from the beginning, using idioms to colour the story."),
                ("The final straw", "Tell a friend about a time you finally lost patience with something, and what pushed you over the edge."),
                ("Lucky break", "Describe something that seemed bad at the time but turned out well, using one idiom for luck and one for change."),
                ("Getting everyone aligned", "Explain to a new colleague how your team agrees on priorities, using idioms common in British offices."),
                ("A tough decision", "Talk about a decision you kept putting off until you had to face it, using idioms where they fit."),
            ]
        case .register:
            [
                ("Running late", "Explain that you'll miss a deadline by two days: first to a close friend helping you, then to a senior client."),
                ("Saying no", "Turn down an invitation: first from a mate to the pub, then from your director to a weekend away-day."),
                ("Complaining", "Complain about a broken laptop: first to your partner, then in a polite but firm call to the shop."),
                ("Good news", "Share that you got a new job: first with your family, then in a short announcement to your current team."),
                ("Asking a favour", "Ask for help moving house: first from your best friend, then from a neighbour you barely know."),
                ("A mistake", "Admit that you sent the wrong file: first to a teammate, then to the client who received it."),
            ]
        case .debate:
            [
                ("Remote work", "Should offices require staff to come in three days a week? Argue your side, then answer the strongest point against it."),
                ("Tipping culture", "Should Britain move away from tipping and pay hospitality staff more instead? Make your case and concede one fair point."),
                ("The four-day week", "Argue for or against a four-day working week, acknowledging the strongest objection and responding to it."),
                ("Phones in schools", "Should smartphones be banned in secondary schools? Take a side, hedge where the evidence is thin, and conclude."),
                ("Cars in city centres", "Should private cars be banned from city centres? Argue one side, then explain the best argument against you."),
                ("AI at work", "Is it fair for employers to use AI to screen job applications? Present a balanced argument and give your verdict."),
            ]
        }
    }
}

/// What the learner asked for. A nil kind means any kind, picked at random.
public struct ChallengeRequest: Equatable, Sendable {
    public var kind: ChallengeKind?
    /// The learner's working level. Challenges are pitched at C1 or above whatever it is.
    public var level: CEFRLevel
    public var seed: UInt64

    public init(kind: ChallengeKind? = nil, level: CEFRLevel, seed: UInt64) {
        self.kind = kind
        self.level = level
        self.seed = seed
    }

    /// The kind to use, chosen from the seed when none was asked for.
    public var resolvedKind: ChallengeKind {
        if let kind { return kind }
        var random = SeededGenerator(seed: seed)
        return ChallengeKind.allCases.randomElement(using: &random) ?? .nuance
    }

    /// At least the kind's own level, and never below C1.
    public var targetLevel: CEFRLevel {
        max(resolvedKind.level, level, .c1)
    }
}

public protocol ChallengeGenerator: Sendable {
    func challenge(for request: ChallengeRequest) async throws -> Scenario
}

extension Scenario {
    /// Shared shape for every generated challenge, whoever wrote it.
    static func challenge(_ request: ChallengeRequest, title: String, task: String, tip: String,
                          keywords: [String], source: FeedbackSource) -> Scenario {
        let kind = request.resolvedKind
        return Scenario(
            id: "challenge.generated.\(kind.rawValue).\(request.seed)",
            category: .challenge, title: title, prompt: task, tip: tip,
            suggestedSeconds: kind.suggestedSeconds, level: request.targetLevel,
            focus: kind.focus, focusKeywords: keywords, origin: .generated(source))
    }
}

/// Builds a challenge from the original situations above. Works offline on every iPhone.
public struct OfflineChallengeGenerator: ChallengeGenerator {
    public init() {}

    public func challenge(for request: ChallengeRequest) async throws -> Scenario {
        let kind = request.resolvedKind
        var random = SeededGenerator(seed: request.seed &+ 7)
        guard let situation = ChallengeIngredients.situations(for: kind).randomElement(using: &random) else {
            throw CatalogueError.empty("challenge situations")
        }
        return .challenge(request, title: situation.title, task: situation.task, tip: kind.tip,
                          keywords: kind.defaultKeywords, source: .builtInRules)
    }
}

/// What the on-device model returns for a challenge, before it is checked.
public struct ChallengeDraft: Equatable, Sendable {
    public var title: String
    public var task: String
    public var tip: String
    /// Phrases a strong answer might use, such as idioms or hedges.
    public var keyPhrases: [String]

    public init(title: String, task: String, tip: String, keyPhrases: [String]) {
        self.title = title
        self.task = task
        self.tip = tip
        self.keyPhrases = keyPhrases
    }

    /// Turns the draft into a challenge scenario, or throws when it's unusable.
    public func validated(for request: ChallengeRequest) throws -> Scenario {
        let kind = request.resolvedKind
        let cleanTask = task.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = SpeechMetricsCalculator.words(in: cleanTask).count
        guard words >= 8, words <= 80 else { throw LanguageModelError.invalidResponse }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTip = tip.trimmingCharacters(in: .whitespacesAndNewlines)
        var seen = Set<String>()
        let phrases = keyPhrases
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"“”'"))) }
            .filter { !$0.isEmpty && SpeechMetricsCalculator.words(in: $0).count <= 6 && seen.insert($0.lowercased()).inserted }
            .prefix(6)
        return .challenge(
            request,
            title: cleanTitle.isEmpty ? kind.title : String(cleanTitle.prefix(40)),
            task: cleanTask,
            tip: cleanTip.isEmpty ? kind.tip : cleanTip,
            keywords: phrases.isEmpty ? kind.defaultKeywords : Array(phrases),
            source: .onDeviceModel)
    }
}
