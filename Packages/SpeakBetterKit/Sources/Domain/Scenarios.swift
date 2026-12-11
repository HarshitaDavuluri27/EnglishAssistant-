import Foundation

public enum ScenarioCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case smallTalk, socialLife, networking, workplace, leadership, freeSpeech, delivery

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .smallTalk: "Small talk"
        case .socialLife: "Social life"
        case .networking: "Networking"
        case .workplace: "Workplace"
        case .leadership: "Leadership"
        case .freeSpeech: "Free speech"
        case .delivery: "Delivery"
        }
    }

    public var summary: String {
        switch self {
        case .smallTalk: "Start and keep light conversations going."
        case .socialLife: "Plans, stories and catching up with friends."
        case .networking: "Introductions and finding common ground."
        case .workplace: "Updates, questions and getting back to people."
        case .leadership: "Explaining decisions and giving feedback."
        case .freeSpeech: "Talk about anything for a minute or two."
        case .delivery: "Energy, pace and clarity on a set text."
        }
    }

    /// SF Symbol name. Kept here so every screen uses the same icon.
    public var symbolName: String {
        switch self {
        case .smallTalk: "bubble.left.and.bubble.right"
        case .socialLife: "person.3"
        case .networking: "person.crop.circle.badge.plus"
        case .workplace: "briefcase"
        case .leadership: "flag"
        case .freeSpeech: "mic"
        case .delivery: "waveform"
        }
    }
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

    public init(id: String, category: ScenarioCategory, title: String, prompt: String, tip: String, suggestedSeconds: Int = 60) {
        self.id = id
        self.category = category
        self.title = title
        self.prompt = prompt
        self.tip = tip
        self.suggestedSeconds = suggestedSeconds
    }
}

/// Offline prompts that work without any language model.
public enum ScenarioCatalogue {
    public static let all: [Scenario] = [
        Scenario(id: "smalltalk.weekend", category: .smallTalk, title: "Your weekend",
                 prompt: "Morning! Did you get up to anything nice at the weekend?",
                 tip: "Answer in two or three sentences, then ask a follow-up question back."),
        Scenario(id: "smalltalk.weather", category: .smallTalk, title: "Rainy Monday",
                 prompt: "Honestly, this weather. Have you been caught in the rain today?",
                 tip: "Share a small detail and turn it into a question about them."),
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
        all.first { !recentScenarioIDs.contains($0.id) } ?? all[0]
    }
}
