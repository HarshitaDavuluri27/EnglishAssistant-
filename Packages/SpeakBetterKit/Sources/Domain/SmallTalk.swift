import Foundation

// Fresh small-talk scenarios: a setting, a person, a topic and the learner's level
// are mixed together. The on-device model writes the opening line when it can;
// otherwise the offline mixer below does, so it works on every iPhone.

/// A place and the person you meet there.
public struct SmallTalkSetting: Equatable, Sendable {
    public var place: String
    public var person: String
    /// The Practice category this setting belongs to.
    public var category: ScenarioCategory
    /// A note on British habits in this setting, when there is one.
    public var culturalNote: String?

    public init(place: String, person: String, category: ScenarioCategory, culturalNote: String? = nil) {
        self.place = place
        self.person = person
        self.category = category
        self.culturalNote = culturalNote
    }
}

/// A topic with original opening lines the other person might say.
public struct SmallTalkTopic: Equatable, Sendable {
    public var name: String
    public var openers: [String]
    /// Lowest level this topic suits; abstract topics wait for B2 and above.
    public var minimumLevel: CEFRLevel

    public init(name: String, openers: [String], minimumLevel: CEFRLevel = .a2) {
        self.name = name
        self.openers = openers
        self.minimumLevel = minimumLevel
    }
}

/// The building blocks. All wording is original to SpeakBetter.
public enum SmallTalkIngredients {
    /// The first setting, used if a filter ever leaves nothing to pick from.
    public static let pub = SmallTalkSetting(
        place: "the local pub on a Friday evening", person: "a friend of a friend at the bar", category: .britishLife,
        culturalNote: "Offer to get the next round; it's how people include each other.")

    public static let settings: [SmallTalkSetting] = [
        pub,
        SmallTalkSetting(place: "a supermarket queue", person: "the person behind you", category: .britishLife,
                         culturalNote: "Keep it light and brief. A gentle joke about the wait is normal."),
        SmallTalkSetting(place: "the office kitchen", person: "a colleague from another team", category: .britishLife,
                         culturalNote: "Offering to make a cuppa is a friendly gesture."),
        SmallTalkSetting(place: "a bus stop in the drizzle", person: "a neighbour you recognise", category: .britishLife,
                         culturalNote: "Weather is the safest opener in Britain. Agree, add a detail, then move on to them."),
        SmallTalkSetting(place: "a work leaving do", person: "someone from finance you've emailed but never met", category: .workplace),
        SmallTalkSetting(place: "the school gate at pick-up time", person: "another parent", category: .socialLife),
        SmallTalkSetting(place: "a barbecue in a friend's garden", person: "your friend's cousin", category: .socialLife,
                         culturalNote: "Bringing something, such as drinks or a dessert, is expected."),
        SmallTalkSetting(place: "a train that's running late", person: "the passenger opposite", category: .smallTalk,
                         culturalNote: "Shared grumbling about delays is a classic British bonding moment."),
        SmallTalkSetting(place: "a networking breakfast", person: "a start-up founder", category: .networking),
        SmallTalkSetting(place: "the lift at work", person: "a senior manager", category: .workplace),
        SmallTalkSetting(place: "a gym changing room", person: "a regular you often see", category: .smallTalk),
        SmallTalkSetting(place: "a hairdresser's chair", person: "the hairdresser", category: .smallTalk),
        SmallTalkSetting(place: "a village fête", person: "a stallholder selling cakes", category: .britishLife,
                         culturalNote: "Compliments on homemade things go down well, and modesty is the usual reply."),
        SmallTalkSetting(place: "a dog park", person: "a dog owner", category: .smallTalk),
    ]

    /// The first topic, used if a filter ever leaves nothing to pick from.
    public static let weather = SmallTalkTopic(name: "the weather", openers: [
        "Can't believe how grey it's been this week. Have you managed to get out at all?",
        "Lovely to see a bit of sun for once! Got anything planned while it lasts?",
    ], minimumLevel: .a1)

    public static let topics: [SmallTalkTopic] = [
        weather,
        SmallTalkTopic(name: "the weekend", openers: [
            "Any plans for the weekend, or are you keeping it quiet?",
            "How was your weekend? Get up to much?",
        ], minimumLevel: .a1),
        SmallTalkTopic(name: "food and cooking", openers: [
            "Something smells good. Are you much of a cook yourself?",
            "Have you tried that new place on the high street yet?",
        ]),
        SmallTalkTopic(name: "travel and holidays", openers: [
            "Have you got any trips coming up? I'm desperate for a holiday.",
            "Where's the best place you've been recently?",
        ]),
        SmallTalkTopic(name: "TV and series", openers: [
            "Have you been watching anything good lately? I need a new series.",
            "Did you see the final last night? I couldn't believe the ending.",
        ]),
        SmallTalkTopic(name: "commuting and transport", openers: [
            "Nightmare getting in this morning. Is your commute any better?",
            "Do you drive in, or are you braving the trains like me?",
        ]),
        SmallTalkTopic(name: "football and sport", openers: [
            "Did you catch the match at the weekend?",
            "Are you into any sport, or have you managed to avoid it?",
        ]),
        SmallTalkTopic(name: "work and careers", openers: [
            "So what is it you do? I don't think I've asked.",
            "How long have you been at the company now?",
        ]),
        SmallTalkTopic(name: "where you're from", openers: [
            "I love your accent. Where are you from originally?",
            "Have you lived round here long?",
        ]),
        SmallTalkTopic(name: "home and neighbourhood", openers: [
            "Are you local? I've only just moved to the area.",
            "Is it me, or is the high street changing really fast?",
        ]),
        SmallTalkTopic(name: "technology and phones", openers: [
            "Do you ever feel like you're glued to your phone? I'm trying to cut down.",
            "Have you tried any of these AI apps everyone's talking about?",
        ], minimumLevel: .b1),
        SmallTalkTopic(name: "work-life balance", openers: [
            "Are you one of those people who can switch off after work? I'm terrible at it.",
            "Do you think a four-day week would ever catch on here?",
        ], minimumLevel: .b2),
        SmallTalkTopic(name: "the housing market", openers: [
            "Everyone seems to be talking about rents at the moment. Is it as bad where you are?",
        ], minimumLevel: .b2),
        SmallTalkTopic(name: "books and ideas", openers: [
            "Read anything that's changed your mind about something lately?",
        ], minimumLevel: .c1),
    ]
}

/// What the learner asked for. Everything left nil is chosen at random.
public struct ScenarioRequest: Equatable, Sendable {
    public var level: CEFRLevel
    public var category: ScenarioCategory?
    /// Changes every time in the app; fixed in tests.
    public var seed: UInt64

    public init(level: CEFRLevel, category: ScenarioCategory? = nil, seed: UInt64) {
        self.level = level
        self.category = category
        self.seed = seed
    }
}

/// The ingredients picked for one request, passed to whoever writes the scenario.
public struct ScenarioRecipe: Equatable, Sendable {
    public var setting: SmallTalkSetting
    public var topic: SmallTalkTopic
    public var level: CEFRLevel
    public var seed: UInt64

    /// Picks a setting and a topic that suit the level and category.
    public init(request: ScenarioRequest) {
        var random = SeededGenerator(seed: request.seed)
        let settings = SmallTalkIngredients.settings.filter { request.category == nil || $0.category == request.category }
        let topics = SmallTalkIngredients.topics.filter { $0.minimumLevel <= request.level }
        setting = (settings.isEmpty ? SmallTalkIngredients.settings : settings).randomElement(using: &random) ?? SmallTalkIngredients.pub
        topic = topics.randomElement(using: &random) ?? SmallTalkIngredients.weather
        level = request.level
        seed = request.seed
    }
}

public protocol ScenarioGenerator: Sendable {
    func scenario(for recipe: ScenarioRecipe) async throws -> Scenario
}

/// Tips that grow with the learner: at B1 the goal is to avoid dead ends; at C1 and
/// C2 it is to steer, joke and show genuine interest with nuance.
public enum LevelTips {
    public static func conversationTip(for level: CEFRLevel) -> String {
        switch level {
        case .a1, .a2: "Answer in a full sentence, then ask one simple question back."
        case .b1: "Give a two or three sentence answer with one specific detail, then ask a follow-up question."
        case .b2: "Add a short story or opinion, link your ideas, and ask an open question that invites them to say more."
        case .c1: "Pick up on something they said, share a view with some nuance, and steer the chat somewhere new."
        case .c2: "Be playful: a bit of understatement or humour, a precise detail, and a question that shows real curiosity."
        }
    }

    public static func suggestedSeconds(for level: CEFRLevel) -> Int {
        switch level {
        case .a1, .a2: 30
        case .b1: 45
        case .b2: 60
        case .c1, .c2: 75
        }
    }
}

/// Builds a scenario from the built-in opening lines. Works offline on every iPhone.
public struct OfflineScenarioGenerator: ScenarioGenerator {
    public init() {}

    public func scenario(for recipe: ScenarioRecipe) async throws -> Scenario {
        var random = SeededGenerator(seed: recipe.seed &+ 1)
        let opener = recipe.topic.openers.randomElement(using: &random) ?? "How's your day going?"
        return Scenario(
            id: "generated.\(recipe.seed)",
            category: recipe.setting.category,
            title: recipe.topic.name.prefix(1).uppercased() + recipe.topic.name.dropFirst(),
            prompt: opener,
            tip: LevelTips.conversationTip(for: recipe.level),
            suggestedSeconds: LevelTips.suggestedSeconds(for: recipe.level),
            level: recipe.level,
            setting: "At \(recipe.setting.place), with \(recipe.setting.person).",
            culturalNote: recipe.setting.culturalNote,
            origin: .generated(.builtInRules)
        )
    }
}

/// What the on-device model returns, before it is checked.
public struct ScenarioDraft: Equatable, Sendable {
    public var title: String
    public var openingLine: String
    public var tip: String
    public var culturalNote: String

    public init(title: String, openingLine: String, tip: String, culturalNote: String) {
        self.title = title
        self.openingLine = openingLine
        self.tip = tip
        self.culturalNote = culturalNote
    }

    /// Turns the draft into a scenario, or throws when it's unusable.
    public func validated(for recipe: ScenarioRecipe) throws -> Scenario {
        let opening = openingLine.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = SpeechMetricsCalculator.words(in: opening).count
        guard words >= 3, words <= 45 else { throw LanguageModelError.invalidResponse }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = culturalNote.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanTip = tip.trimmingCharacters(in: .whitespacesAndNewlines)
        return Scenario(
            id: "generated.\(recipe.seed)",
            category: recipe.setting.category,
            title: cleanTitle.isEmpty ? recipe.topic.name.capitalized : String(cleanTitle.prefix(40)),
            prompt: opening,
            tip: cleanTip.isEmpty ? LevelTips.conversationTip(for: recipe.level) : cleanTip,
            suggestedSeconds: LevelTips.suggestedSeconds(for: recipe.level),
            level: recipe.level,
            setting: "At \(recipe.setting.place), with \(recipe.setting.person).",
            culturalNote: note.isEmpty ? recipe.setting.culturalNote : note,
            origin: .generated(.onDeviceModel)
        )
    }
}
