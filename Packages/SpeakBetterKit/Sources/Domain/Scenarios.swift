import Foundation

public enum ScenarioCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case smallTalk, britishLife, socialLife, networking, workplace, leadership, challenge, freeSpeech, delivery

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .smallTalk: "Small talk"
        case .britishLife: "British life"
        case .socialLife: "Social life"
        case .networking: "Networking"
        case .workplace: "Workplace"
        case .leadership: "Leadership"
        case .challenge: "C1 to C2 challenges"
        case .freeSpeech: "Free speech"
        case .delivery: "Delivery"
        }
    }

    public var summary: String {
        switch self {
        case .smallTalk: "Start and keep light conversations going."
        case .britishLife: "The pub, the queue, the weather and the office kitchen, the British way."
        case .socialLife: "Plans, stories and catching up with friends."
        case .networking: "Introductions and finding common ground."
        case .workplace: "Updates, questions and getting back to people."
        case .leadership: "Explaining decisions and giving feedback."
        case .challenge: "Nuance, idioms, tone shifts, persuasion and debate: the road to C2."
        case .freeSpeech: "Talk about anything for a minute or two."
        case .delivery: "Energy, pace and clarity on a set text."
        }
    }

    /// Categories where the app coaches the conversation itself: dead ends,
    /// follow-up questions and detail.
    public var isConversational: Bool {
        switch self {
        case .smallTalk, .britishLife, .socialLife, .networking, .workplace, .leadership: true
        case .challenge, .freeSpeech, .delivery: false
        }
    }

    /// SF Symbol name. Kept here so every screen uses the same icon.
    public var symbolName: String {
        switch self {
        case .smallTalk: "bubble.left.and.bubble.right"
        case .britishLife: "cup.and.saucer"
        case .socialLife: "person.3"
        case .networking: "person.crop.circle.badge.plus"
        case .workplace: "briefcase"
        case .leadership: "flag"
        case .challenge: "mountain.2"
        case .freeSpeech: "mic"
        case .delivery: "waveform"
        }
    }
}

/// Where a scenario came from.
public enum ScenarioOrigin: Codable, Equatable, Hashable, Sendable {
    /// The built-in list below.
    case catalogue
    /// Made fresh for the learner, by the on-device model or the offline mixer.
    case generated(FeedbackSource)
    /// A spoken follow-up question after a LearnEnglish lesson.
    case lessonFollowUp(lessonID: String)
}

/// A speaking task. All prompts are original to SpeakBetter.
public struct Scenario: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var category: ScenarioCategory
    public var title: String
    /// What the other person says, or the task.
    public var prompt: String
    /// A short hint about what a good answer does.
    public var tip: String
    public var suggestedSeconds: Int
    /// The level the scenario was pitched at, when it was made for one.
    public var level: CEFRLevel?
    /// Where it happens and who is speaking, for example "Your local pub, a regular at the bar".
    public var setting: String?
    /// A short note on British habits that matter here, such as understatement.
    public var culturalNote: String?
    /// For lesson follow-ups: the grammar or skill the answer should show.
    public var focus: String?
    /// Words that show the focus language was used, for the built-in check.
    public var focusKeywords: [String]
    public var origin: ScenarioOrigin

    public init(id: String, category: ScenarioCategory, title: String, prompt: String, tip: String, suggestedSeconds: Int = 60,
                level: CEFRLevel? = nil, setting: String? = nil, culturalNote: String? = nil, focus: String? = nil,
                focusKeywords: [String] = [], origin: ScenarioOrigin = .catalogue) {
        self.id = id
        self.category = category
        self.title = title
        self.prompt = prompt
        self.tip = tip
        self.suggestedSeconds = suggestedSeconds
        self.level = level
        self.setting = setting
        self.culturalNote = culturalNote
        self.focus = focus
        self.focusKeywords = focusKeywords
        self.origin = origin
    }

    /// Which coaching suits an answer to this scenario.
    public var coaching: CoachingStyle {
        if case .lessonFollowUp = origin { return .languageCheck }
        if category == .challenge { return .languageCheck }
        return category.isConversational ? .conversation : .none
    }

    /// What a spoken answer is checked against, for language-check coaching.
    public var answerContext: AnswerContext {
        AnswerContext(prompt: prompt, focus: focus ?? "clear, accurate English", focusKeywords: focusKeywords,
                      mode: .spoken, level: level ?? .b1)
    }
}

/// What the app looks at after an answer, beyond the speech measurements.
public enum CoachingStyle: Equatable, Sendable {
    /// Dead ends, follow-up questions, detail and a better reply.
    case conversation
    /// Grammar and vocabulary in the answer to a lesson question.
    case languageCheck
    /// Reading aloud and free speech: measurements only.
    case none
}

/// Offline prompts that work without any language model.
public enum ScenarioCatalogue {
    /// The first scenario, and the one to use whenever a lookup finds nothing.
    public static let starter = Scenario(id: "smalltalk.weekend", category: .smallTalk, title: "Your weekend",
                                         prompt: "Morning! Did you get up to anything nice at the weekend?",
                                         tip: "Answer in two or three sentences, then ask a follow-up question back.")

    public static let all: [Scenario] = [
        starter,
        Scenario(id: "smalltalk.weather", category: .smallTalk, title: "Rainy Monday",
                 prompt: "Honestly, this weather. Have you been caught in the rain today?",
                 tip: "Share a small detail and turn it into a question about them."),
        Scenario(id: "british.pub", category: .britishLife, title: "At the pub",
                 prompt: "Busy in here tonight, isn't it? What are you having?",
                 tip: "Answer, then offer something back: in a round, you'd offer to get the next one.",
                 setting: "Your local pub, a friend of a friend at the bar",
                 culturalNote: "Rounds are a big deal. Offering to get the next drink is polite, even if they say no."),
        Scenario(id: "british.queue", category: .britishLife, title: "In the queue",
                 prompt: "Sorry, is this the queue for the tills, or are you just browsing?",
                 tip: "Confirm politely and add a light, friendly comment about the wait.",
                 setting: "A supermarket on a Saturday, a stranger behind you",
                 culturalNote: "Queues are taken seriously. A small joke about the wait is a normal way to be friendly."),
        Scenario(id: "british.kitchen", category: .britishLife, title: "Office kitchen",
                 prompt: "I'm putting the kettle on. Do you want one? How do you take it?",
                 tip: "Accept or decline warmly, say how you take your tea, and ask them something back.",
                 setting: "The kitchen at work, a colleague from another team",
                 culturalNote: "Offering to make tea is a small act of friendliness. \"Milk, no sugar, please\" is all they need."),
        Scenario(id: "british.indirect", category: .britishLife, title: "Reading between the lines",
                 prompt: "Your idea's interesting. I'm just not sure it's quite the right time for it.",
                 tip: "Show you've understood the polite \"no\", stay positive, and ask what would make it work.",
                 setting: "A meeting with your manager",
                 culturalNote: "British people often say no indirectly. \"Interesting\" and \"not quite\" usually mean they have doubts."),
        Scenario(id: "social.plans", category: .socialLife, title: "Making plans",
                 prompt: "A few of us are going for dinner on Friday. Fancy coming along?",
                 tip: "Accept or decline politely and suggest an alternative if you can't make it."),
        Scenario(id: "social.holiday", category: .socialLife, title: "A recent trip",
                 prompt: "I heard you went away recently. Where did you go?",
                 tip: "Tell a short story with a beginning, a highlight and how it ended."),
        Scenario(id: "networking.intro", category: .networking, title: "Introduce yourself",
                 prompt: "Hi, I don't think we've met. What brings you to this event?",
                 tip: "Say who you are in one line, then find something you have in common."),
        Scenario(id: "networking.followup", category: .networking, title: "Keep it going",
                 prompt: "So, how did you end up working in your field?",
                 tip: "Give a brief answer and show curiosity about their path too."),
        Scenario(id: "workplace.update", category: .workplace, title: "Quick update",
                 prompt: "Have you got a minute? Where are we with the report?",
                 tip: "Give the status, one blocker and when you'll get back to them."),
        Scenario(id: "workplace.unsure", category: .workplace, title: "Not sure yet",
                 prompt: "Can you confirm the numbers before the meeting this afternoon?",
                 tip: "It's fine not to know. Say what you'll check and by when."),
        Scenario(id: "leadership.decision", category: .leadership, title: "Explain a decision",
                 prompt: "Why did we decide to move the launch back a fortnight?",
                 tip: "State the decision, the main reason and what happens next."),
        Scenario(id: "leadership.feedback", category: .leadership, title: "Give feedback",
                 prompt: "How do you think my presentation went this morning?",
                 tip: "Start with something specific that worked, then one suggestion."),
        Scenario(id: "challenge.understatement", category: .challenge, title: "Say it the British way",
                 prompt: "Your weekend was a disaster: the car broke down and it rained all day. Tell a colleague about it using understatement.",
                 tip: "Play it down for effect: \"not exactly ideal\", \"a bit of a nightmare\", \"could have gone better\".",
                 suggestedSeconds: 60, level: .c1, focus: "understatement and light humour",
                 focusKeywords: ["not exactly", "a bit of", "could have gone better", "not the best", "slightly"]),
        Scenario(id: "challenge.register", category: .challenge, title: "Change the tone",
                 prompt: "Explain the same delay twice: first to a close friend, then to a senior client.",
                 tip: "Same facts, different words: casual phrasal verbs for the friend, careful formal phrases for the client.",
                 suggestedSeconds: 90, level: .c1, focus: "shifting register between informal and formal",
                 focusKeywords: ["apologies", "unfortunately", "I'm afraid", "running late", "held up"]),
        Scenario(id: "challenge.persuade", category: .challenge, title: "Win them round",
                 prompt: "Persuade a sceptical manager to let the team trial a four-day week for three months.",
                 tip: "Acknowledge their worry, give evidence, offer a safeguard, and finish with a clear ask.",
                 suggestedSeconds: 90, level: .c1, focus: "persuasion with concession and evidence",
                 focusKeywords: ["I appreciate", "admittedly", "what if", "the evidence", "on balance"]),
        Scenario(id: "challenge.debate", category: .challenge, title: "Both sides",
                 prompt: "Should central London ban private cars? Argue one side, then the strongest point against you.",
                 tip: "Use hedging (\"arguably\", \"it could be said\") and contrast (\"whereas\", \"that said\").",
                 suggestedSeconds: 120, level: .c2, focus: "balanced argument and hedging",
                 focusKeywords: ["arguably", "that said", "whereas", "on the other hand", "it could be said"]),
        Scenario(id: "challenge.idioms", category: .challenge, title: "Idioms in context",
                 prompt: "Tell the story of a project that nearly failed, using two or three idioms naturally.",
                 tip: "Try \"by the skin of our teeth\", \"back to square one\" or \"the last straw\", but only where they fit.",
                 suggestedSeconds: 90, level: .c2, focus: "natural idioms",
                 focusKeywords: ["skin of our teeth", "square one", "last straw", "in the nick of time", "hit the ground running"]),
        Scenario(id: "challenge.nuance", category: .challenge, title: "Shades of meaning",
                 prompt: "A friend asks what you really thought of a film you found disappointing but well acted. Be honest and kind.",
                 tip: "Balance praise and criticism with precise words: \"underwhelming\", \"compelling\", \"fell flat\".",
                 suggestedSeconds: 60, level: .c2, focus: "precise evaluative vocabulary",
                 focusKeywords: ["underwhelming", "compelling", "fell flat", "to be fair", "didn't quite"]),
        Scenario(id: "free.morning", category: .freeSpeech, title: "Your ideal morning",
                 prompt: "Describe your ideal morning from the moment you wake up.",
                 tip: "Use linking words such as first, after that and by the time.", suggestedSeconds: 90),
        Scenario(id: "delivery.news", category: .delivery, title: "Read with energy",
                 prompt: "Read aloud: \"Good news, everyone. The new café opens on Monday, and the first coffee is on the house.\"",
                 tip: "Stress the important words and pause briefly at the commas.", suggestedSeconds: 20),
    ]

    public static func scenarios(in category: ScenarioCategory) -> [Scenario] {
        all.filter { $0.category == category }
    }

    public static func scenario(id: String) -> Scenario? {
        all.first { $0.id == id }
    }

    /// The scenario Today recommends: the first one in a goal-related category not practised recently.
    public static func recommended(recentScenarioIDs: [String]) -> Scenario {
        all.first { !recentScenarioIDs.contains($0.id) } ?? starter
    }
}
