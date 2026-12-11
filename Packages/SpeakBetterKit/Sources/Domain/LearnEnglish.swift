import Foundation

// LearnEnglish (British Council) lessons, for personal use. The app keeps a small
// catalogue of links organised by level and skill and opens the real pages in an
// in-app browser. It never copies or stores their content, and can't read scores
// from their site, so the learner marks a lesson done. After a lesson, SpeakBetter
// asks its own follow-up questions on the same topic.

public enum LessonSkill: String, Codable, CaseIterable, Identifiable, Sendable {
    case grammar, listening, speaking, writing, reading

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .grammar: "Grammar"
        case .listening: "Listening"
        case .speaking: "Speaking"
        case .writing: "Writing"
        case .reading: "Reading"
        }
    }

    public var symbolName: String {
        switch self {
        case .grammar: "textformat"
        case .listening: "ear"
        case .speaking: "bubble.left.and.bubble.right"
        case .writing: "pencil.line"
        case .reading: "newspaper"
        }
    }

    /// The skill whose level this lesson's results count towards.
    public var languageSkill: LanguageSkill {
        switch self {
        // Reading lessons are answered in writing, so they build writing.
        case .grammar, .writing, .reading: .writing
        case .listening: .listening
        case .speaking: .speaking
        }
    }
}

/// A link to a LearnEnglish page, with the app's own notes about it.
public struct ExternalLesson: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var title: String
    public var level: CEFRLevel
    public var skill: LessonSkill
    public var url: URL
    /// The grammar point or theme, in the app's words. Drives the follow-up questions.
    public var focus: String
    /// Words that show the learner used the lesson's language (for the built-in check).
    public var focusKeywords: [String]
    /// A spoken follow-up question, original to SpeakBetter.
    public var speakingQuestion: String
    /// A written follow-up task, original to SpeakBetter.
    public var writingQuestion: String
    public var minutes: Int
    /// Who publishes the page, for attribution.
    public var source: String

    public var attribution: String {
        "From \(source). Opened for your personal study; nothing is copied into SpeakBetter."
    }
}

public enum LessonSources {
    public static let learnEnglish = "LearnEnglish (British Council)"
    public static let bbc = "BBC"
    public static let guardian = "The Guardian"
}

public enum LessonCatalogue {
    static let base = "https://learnenglish.britishcouncil.org/free-resources/"

    private static func lesson(_ path: String, _ title: String, _ level: CEFRLevel, _ skill: LessonSkill, focus: String,
                               keywords: [String] = [], speak: String, write: String, minutes: Int = 15) -> ExternalLesson {
        ExternalLesson(id: "le." + path.replacingOccurrences(of: "/", with: "."), title: title, level: level, skill: skill,
                       url: URL(string: base + path)!, focus: focus, focusKeywords: keywords,
                       speakingQuestion: speak, writingQuestion: write, minutes: minutes, source: LessonSources.learnEnglish)
    }

    private static func authenticLesson(_ id: String, _ title: String, url: String, source: String, skill: LessonSkill, focus: String,
                                  speak: String, write: String, minutes: Int = 30) -> ExternalLesson {
        ExternalLesson(id: "authentic." + id, title: title, level: .c2, skill: skill, url: URL(string: url)!, focus: focus,
                       focusKeywords: [], speakingQuestion: speak, writingQuestion: write, minutes: minutes, source: source)
    }

    public static let all: [ExternalLesson] = grammar + listening + speaking + writing + authentic

    /// Real British material for C1 to C2: native speed, humour, idiom and argument.
    /// Each is a programme or series page; pick any recent episode or article.
    static let authentic: [ExternalLesson] = [
        authenticLesson("just-a-minute", "Just a Minute (BBC Radio 4)", url: "https://www.bbc.co.uk/programmes/b006s5dp", source: LessonSources.bbc,
                  skill: .listening, focus: "fast, witty British speech and wordplay",
                  speak: "Talk for one minute on the topic \"queues\" without hesitating or repeating yourself, and try one light joke.",
                  write: "Write down two jokes or bits of wordplay you heard and explain why they're funny."),
        authenticLesson("in-our-time", "In Our Time (BBC Radio 4)", url: "https://www.bbc.co.uk/programmes/b006qykl", source: LessonSources.bbc,
                  skill: .listening, focus: "academic discussion and precise vocabulary",
                  speak: "Summarise the episode's main argument in a minute, then say which expert you found most convincing and why.",
                  write: "Write a 150-word summary of the episode, using at least three words you learnt from it."),
        authenticLesson("desert-island-discs", "Desert Island Discs (BBC Radio 4)", url: "https://www.bbc.co.uk/programmes/b006qnmr", source: LessonSources.bbc,
                  skill: .listening, focus: "personal storytelling and interviewing",
                  speak: "Pick one song that matters to you and tell the story behind it, as the guests do.",
                  write: "Write the three questions you would ask this guest next, and why."),
        authenticLesson("infinite-monkey-cage", "The Infinite Monkey Cage (BBC Radio 4)", url: "https://www.bbc.co.uk/programmes/b00snr0w", source: LessonSources.bbc,
                  skill: .listening, focus: "banter, irony and explaining ideas simply",
                  speak: "Explain one idea from the episode to a friend in the pub, keeping it light.",
                  write: "Write a short paragraph on the idea from the episode that surprised you most."),
        authenticLesson("guardian-long-read", "The Long Read (The Guardian)", url: "https://www.theguardian.com/news/series/the-long-read", source: LessonSources.guardian,
                  skill: .reading, focus: "complex argument, nuance and stance",
                  speak: "Give a two-minute reaction to the article: what's the writer's argument, and where do you disagree?",
                  write: "Write a 200-word response to the article that agrees in part and challenges one point, with hedging."),
        authenticLesson("today-in-focus", "Today in Focus (The Guardian podcast)", url: "https://www.theguardian.com/news/series/todayinfocus", source: LessonSources.guardian,
                  skill: .listening, focus: "news analysis at natural speed",
                  speak: "Explain the story from today's episode to someone who hasn't heard about it, with your own view.",
                  write: "Write a short briefing note on the story: the facts, the disagreement, and what happens next."),
    ]

    static let grammar: [ExternalLesson] = [
        lesson("grammar/b1-b2/present-perfect", "Present perfect", .b1, .grammar,
               focus: "present perfect for experiences and recent news", keywords: ["have been", "I've", "have you ever", "has", "haven't"],
               speak: "Tell me about something you've done for the first time this year, and how it went.",
               write: "Write a short message to a friend with three pieces of news from your week, using the present perfect."),
        lesson("grammar/b1-b2/past-perfect", "Past perfect", .b1, .grammar,
               focus: "past perfect for the earlier of two past events", keywords: ["had", "I'd", "already"],
               speak: "Describe a time you arrived somewhere and something had already happened.",
               write: "Write a short story (5 or 6 sentences) that starts: \"By the time I got to the station, …\""),
        lesson("grammar/b1-b2/conditionals-zero-first-second", "Conditionals: zero, first and second", .b1, .grammar,
               focus: "real and hypothetical conditionals", keywords: ["if", "would", "will", "unless"],
               speak: "If you could live anywhere in the UK, where would it be and why?",
               write: "Write a short paragraph: what will you do if the weather is good this weekend, and what would you do if you won a holiday?"),
        lesson("grammar/b1-b2/question-tags", "Question tags", .b1, .grammar,
               focus: "question tags to invite agreement", keywords: ["isn't it", "don't you", "aren't", "wasn't it", "didn't you", "haven't you"],
               speak: "Start three bits of small talk with a colleague using question tags, like \"Cold today, isn't it?\"",
               write: "Write four friendly openers you could use at a work party, each with a question tag."),
        lesson("grammar/b1-b2/phrasal-verbs", "Phrasal verbs", .b1, .grammar,
               focus: "everyday phrasal verbs", keywords: ["up", "out", "off", "over", "on", "back"],
               speak: "Talk about your morning routine using at least three phrasal verbs, such as get up or set off.",
               write: "Write a short message cancelling plans with a friend, using at least three phrasal verbs."),
        lesson("grammar/b1-b2/present-perfect-simple-continuous", "Present perfect simple and continuous", .b1, .grammar,
               focus: "present perfect continuous for ongoing activity", keywords: ["have been", "I've been", "has been"],
               speak: "What have you been working on lately, and what have you finished?",
               write: "Write an update to your manager about a project: what you've been doing and what you've done."),
        lesson("grammar/b1-b2/contrasting-ideas-although-despite-others", "Contrasting ideas: although and despite", .b1, .grammar,
               focus: "contrast with although, despite and however", keywords: ["although", "despite", "however", "even though", "in spite of"],
               speak: "Talk about something you enjoy even though it has a downside.",
               write: "Write a short review of a place you visited, giving one good and one bad point using although or despite."),
        lesson("grammar/b1-b2/relative-clauses-non-defining-relative-clauses", "Non-defining relative clauses", .b2, .grammar,
               focus: "adding extra information with which, who and whose", keywords: ["which", "who", "whose", "where"],
               speak: "Describe your hometown, adding extra details with which, who or where.",
               write: "Write a short profile of a friend or colleague with at least two non-defining relative clauses."),
        lesson("grammar/b1-b2/conditionals-third-mixed", "Conditionals: third and mixed", .b2, .grammar,
               focus: "third and mixed conditionals for regrets and alternative pasts", keywords: ["would have", "if I had", "if I'd", "wouldn't have"],
               speak: "Tell me about a decision that changed your life. What would have happened if you'd chosen differently?",
               write: "Write a paragraph about a past mistake and how things would be different now if it hadn't happened."),
        lesson("grammar/b1-b2/modals-deductions-about-past", "Modals: deductions about the past", .b2, .grammar,
               focus: "must have, might have and can't have", keywords: ["must have", "might have", "can't have", "could have", "may have"],
               speak: "A colleague didn't turn up to a meeting. Speculate about what might have happened.",
               write: "Write three or four sentences guessing why a friend hasn't replied to your messages."),
        lesson("grammar/b1-b2/wishes-wish-if-only", "Wishes: wish and if only", .b2, .grammar,
               focus: "wish and if only for regrets and wishes", keywords: ["wish", "if only"],
               speak: "What do you wish were different about your daily routine?",
               write: "Write a short paragraph about three things you wish you had known when you first moved to a new place."),
        lesson("grammar/b1-b2/reported-speech-reporting-verbs", "Reported speech: reporting verbs", .b2, .grammar,
               focus: "reporting verbs such as suggest, insist and admit", keywords: ["suggested", "insisted", "admitted", "explained", "promised", "warned"],
               speak: "Tell me about a recent meeting or chat: what did people suggest, admit or promise?",
               write: "Write a short email summarising what three people said in a meeting, using different reporting verbs."),
        lesson("grammar/b1-b2/future-continuous-future-perfect", "Future continuous and future perfect", .b2, .grammar,
               focus: "future continuous and future perfect", keywords: ["will be", "will have", "I'll be", "I'll have"],
               speak: "Where do you think you'll be living, and what will you have achieved, in five years?",
               write: "Write a short paragraph about what you'll be doing and what you'll have finished by this time next year."),
        lesson("grammar/b1-b2/british-english-american-english", "British and American English", .b2, .grammar,
               focus: "British words and spellings", keywords: ["flat", "queue", "holiday", "mobile", "colour", "lorry", "pavement"],
               speak: "Describe your neighbourhood using British words, such as high street, flat and pavement.",
               write: "Write a short message to a British friend about your plans, using British spellings and words."),
        lesson("grammar/c1/emphasis-cleft-sentences-inversion-auxiliaries", "Emphasis: cleft sentences, inversion and auxiliaries", .c1, .grammar,
               focus: "cleft sentences and emphatic do", keywords: ["what I", "it was", "the thing", "do ", "did "],
               speak: "What is it that you find hardest about speaking English, and what really does help?",
               write: "Write a paragraph about what you love about where you live, using at least two cleft sentences."),
        lesson("grammar/c1/inversion-after-negative-adverbials", "Inversion after negative adverbials", .c1, .grammar,
               focus: "inversion after never, not only, rarely and no sooner", keywords: ["never have", "not only", "rarely", "no sooner", "hardly", "only when", "little did"],
               speak: "Describe a surprising experience, starting with \"Never have I…\" or \"Not only…\"",
               write: "Write a short, dramatic paragraph about a travel disaster using at least two inversions."),
        lesson("grammar/c1/participle-clauses", "Participle clauses", .c1, .grammar,
               focus: "participle clauses to say more in fewer words", keywords: ["having", "ing ", "-ing"],
               speak: "Describe your journey to work or study, linking actions with participle clauses like \"Having locked up, I…\"",
               write: "Rewrite a short paragraph about your weekend, combining sentences with participle clauses."),
        lesson("grammar/c1/ellipsis", "Ellipsis", .c1, .grammar,
               focus: "leaving out words to sound natural", keywords: ["hope so", "think so", "might", "would", "did too", "neither"],
               speak: "Answer these quickly and naturally: Coming tonight? Finished the report? Want a tea?",
               write: "Write a short chat between two colleagues where they use ellipsis naturally."),
        lesson("grammar/c1/modals-probability", "Modals: probability", .c1, .grammar,
               focus: "degrees of probability with modals and phrases", keywords: ["bound to", "likely", "might well", "could well", "may well", "unlikely"],
               speak: "How likely do you think it is that people will work four days a week in ten years? Why?",
               write: "Write a paragraph predicting how your industry will change, using a range of probability expressions."),
        lesson("grammar/c1/unreal-time", "Unreal time", .c1, .grammar,
               focus: "it's time, I'd rather and as if for unreal situations", keywords: ["it's time", "rather", "as if", "as though", "suppose"],
               speak: "Talk about something it's high time you did, and something you'd rather people didn't do.",
               write: "Write a short complaint, in a polite British tone, using it's time and I'd rather."),
        lesson("grammar/c1/advanced-passives-review", "Advanced passives", .c1, .grammar,
               focus: "passives for formal and impersonal style", keywords: ["is said", "is thought", "has been", "was being", "is believed", "to have been"],
               speak: "Describe a local legend or rumour using phrases like \"It's said that…\"",
               write: "Write a short news-style report of an event in your town, using at least three passive forms."),
    ]

    static let listening: [ExternalLesson] = [
        lesson("listening/b1/phone-call-customer", "A phone call from a customer", .b1, .listening,
               focus: "handling a customer call politely", speak: "Tell me about a time you had to deal with a problem on the phone.",
               write: "Write a polite email replying to a customer who is unhappy with a late delivery."),
        lesson("listening/b1/weather-forecast", "A weather forecast", .b1, .listening,
               focus: "weather vocabulary", speak: "Describe the weather this week as if you were chatting at a bus stop.",
               write: "Write a short message to a friend planning a day out, mentioning the forecast."),
        lesson("listening/b1/meeting-old-friend", "Meeting an old friend", .b1, .listening,
               focus: "catching up with someone", speak: "Imagine you bump into an old friend. Catch up: what's new with you, and what do you ask them?",
               write: "Write a message to an old friend suggesting you meet up, with your news."),
        lesson("listening/b1/chatting-about-series", "Chatting about a series", .b1, .listening,
               focus: "giving opinions on TV", speak: "Recommend a series you've enjoyed, without spoilers, and ask what they're watching.",
               write: "Write a short review of a series you've watched recently."),
        lesson("listening/b1/work-life-balance", "Work–life balance", .b1, .listening,
               focus: "talking about work and free time", speak: "How do you balance work and free time? What would you change?",
               write: "Write a paragraph giving advice to a colleague who is working too much."),
        lesson("listening/b1/chemist", "At the chemist", .b1, .listening,
               focus: "asking for advice in a shop", speak: "You've got a sore throat. Ask the pharmacist for advice and follow up on what they say.",
               write: "Write a short message to your manager saying you're unwell and what you'll do."),
        lesson("listening/b2/talk-about-motivation", "A talk about motivation", .b2, .listening,
               focus: "motivation and goals", speak: "What keeps you motivated when learning English gets hard?",
               write: "Write a paragraph about a goal you're working towards and how you stay motivated."),
        lesson("listening/b2/digital-detox-podcast", "A digital detox podcast", .b2, .listening,
               focus: "technology habits", speak: "Could you go a week without your phone? What would be hardest?",
               write: "Write an opinion paragraph: should people take regular breaks from social media?"),
        lesson("listening/b2/film-reviews", "Film reviews", .b2, .listening,
               focus: "describing and evaluating films", speak: "Describe a film that surprised you, and say what worked and what didn't.",
               write: "Write a short film review with a clear recommendation."),
        lesson("listening/b2/getting-advice", "Getting advice", .b2, .listening,
               focus: "asking for and giving advice", speak: "A friend is thinking of moving to London. What advice would you give?",
               write: "Write a reply to a friend asking for advice about a job offer."),
        lesson("listening/b2/office-party-planning", "Office party planning", .b2, .listening,
               focus: "making suggestions and agreeing", speak: "You're planning a team night out. Suggest ideas and respond to objections.",
               write: "Write an email to your team proposing plans for an end-of-year get-together."),
        lesson("listening/b2/talking-about-rumours", "Talking about rumours", .b2, .listening,
               focus: "reporting and speculating", speak: "Talk about a rumour you heard once and whether it turned out to be true.",
               write: "Write a short paragraph about how rumours spread at work."),
        lesson("listening/c1/job-interview", "A job interview", .c1, .listening,
               focus: "presenting yourself with confidence", speak: "Tell me about a challenge you faced at work and how you handled it.",
               write: "Write a short cover letter paragraph showing why you're right for a job you'd like."),
        lesson("listening/c1/introverts-redressing-balance", "Introverts: redressing the balance", .c1, .listening,
               focus: "personality and communication", speak: "Are you more of an introvert or an extrovert? How does it show at work?",
               write: "Write an argument for or against open-plan offices, considering introverts."),
        lesson("listening/c1/catching-after-trip", "Catching up after a trip", .c1, .listening,
               focus: "storytelling and reacting", speak: "Tell a story about a trip with a twist, and react naturally to the other person's questions.",
               write: "Write a lively message to a friend about a trip that didn't go to plan."),
        lesson("listening/c1/challenges-work", "Challenges at work", .c1, .listening,
               focus: "discussing problems diplomatically", speak: "Describe a workplace problem and suggest a solution without blaming anyone.",
               write: "Write a diplomatic email raising a concern with a colleague."),
        lesson("listening/c1/tech-addiction", "Tech addiction", .c1, .listening,
               focus: "arguing a nuanced position", speak: "Is tech addiction a real problem or a moral panic? Give a balanced view.",
               write: "Write a balanced paragraph on whether children should have smartphones."),
        lesson("listening/c1/history-hand-gestures", "The history of hand gestures", .c1, .listening,
               focus: "explaining ideas from a talk", speak: "Which gestures do people use where you grew up, and how are they different in Britain?",
               write: "Write a paragraph comparing body language in two cultures you know."),
    ]

    static let speaking: [ExternalLesson] = [
        lesson("speaking/b1/keeping-conversation-going", "Keeping a conversation going", .b1, .speaking,
               focus: "follow-up questions and showing interest", keywords: ["really", "how", "what", "oh"],
               speak: "Someone says: \"I've just got back from Cornwall.\" Keep the conversation going for a minute.",
               write: "Write five follow-up questions you could ask someone who has just started a new job."),
        lesson("speaking/b1/responding-news", "Responding to news", .b1, .speaking,
               focus: "reacting to good and bad news", keywords: ["congratulations", "sorry to hear", "brilliant", "oh no", "that's great"],
               speak: "A colleague tells you they're getting married, then that their cat is ill. React to each.",
               write: "Write two short replies: one to good news and one to bad news from a friend."),
        lesson("speaking/b1/agreeing-disagreeing", "Agreeing and disagreeing", .b1, .speaking,
               focus: "polite agreement and disagreement", keywords: ["I see what you mean", "I'm not sure", "I agree", "fair point", "to be honest"],
               speak: "Someone says: \"London is the best city in the world.\" Partly agree and partly disagree, politely.",
               write: "Write a polite reply disagreeing with a colleague's suggestion."),
        lesson("speaking/b1/asking-favour", "Asking a favour", .b1, .speaking,
               focus: "polite requests", keywords: ["would you mind", "could you", "I was wondering", "do you think"],
               speak: "Ask a neighbour to take in a parcel for you while you're away.",
               write: "Write a polite message asking a colleague to cover your shift."),
        lesson("speaking/b2/persuading-someone-do-something", "Persuading someone", .b2, .speaking,
               focus: "persuasion", keywords: ["imagine", "think about", "the thing is", "wouldn't it", "trust me"],
               speak: "Persuade a friend to come on a weekend walking trip in the Lake District.",
               write: "Write a short persuasive message convincing your team to try a new tool."),
        lesson("speaking/b2/challenging-someones-ideas", "Challenging someone's ideas", .b2, .speaking,
               focus: "challenging ideas tactfully", keywords: ["but what about", "have you considered", "I wonder if", "I take your point"],
               speak: "Your manager wants everyone back in the office five days a week. Challenge the idea tactfully.",
               write: "Write a tactful email questioning a decision you disagree with."),
        lesson("speaking/b2/giving-advice", "Giving advice", .b2, .speaking,
               focus: "advice with should, could and if I were you", keywords: ["if I were you", "you could", "you should", "have you thought about", "might be worth"],
               speak: "A friend feels nervous speaking English at work. Give them advice.",
               write: "Write a short reply to a forum post from someone struggling to make friends in the UK."),
        lesson("speaking/b2/dealing-problem", "Dealing with a problem", .b2, .speaking,
               focus: "complaining politely and finding solutions", keywords: ["I'm afraid", "would it be possible", "I'd appreciate", "unfortunately"],
               speak: "Your hotel room is noisy. Complain politely at reception and ask for a solution.",
               write: "Write a polite complaint to a landlord about a broken boiler."),
    ]

    static let writing: [ExternalLesson] = [
        lesson("writing/b1/restaurant-review", "A restaurant review", .b1, .writing,
               focus: "reviews and opinions", speak: "Tell me about a restaurant you'd recommend and why.",
               write: "Write a short review of a café or restaurant you know."),
        lesson("writing/b1/email-giving-holiday-advice", "An email giving holiday advice", .b1, .writing,
               focus: "informal emails and advice", speak: "A friend is visiting your home town. What should they see?",
               write: "Write an email to a friend giving advice about visiting a place you know well."),
        lesson("writing/b1/reflective-writing", "Reflective writing", .b1, .writing,
               focus: "reflecting on experience", speak: "What have you learnt from this week's English practice?",
               write: "Write a short reflection on something that went well and something you'd do differently."),
        lesson("writing/b2/opinion-essay", "An opinion essay", .b2, .writing,
               focus: "structured opinion writing", speak: "Should everyone learn a second language at school? Give your view with reasons.",
               write: "Write a short opinion essay: Is working from home better than working in an office?"),
        lesson("writing/b2/letter-complaint", "A letter of complaint", .b2, .writing,
               focus: "formal complaints", speak: "Describe a time you complained about a product or service.",
               write: "Write a formal complaint about a train journey that went wrong."),
        lesson("writing/b2/informal-email-friend", "An informal email to a friend", .b2, .writing,
               focus: "informal tone and phrasal verbs", speak: "Catch a friend up on your news since you last spoke.",
               write: "Write an informal email to a friend you haven't seen for months."),
        lesson("writing/c1/opinion-essay", "An opinion essay (C1)", .c1, .writing,
               focus: "nuanced argument and hedging", speak: "Is social media good for democracy? Give a balanced view.",
               write: "Write an essay paragraph on whether cities should ban cars from their centres."),
        lesson("writing/c1/response-complaint", "A response to a complaint", .c1, .writing,
               focus: "diplomatic formal replies", speak: "How would you calm down an unhappy customer on the phone?",
               write: "Write a diplomatic reply to a customer whose order arrived damaged."),
        lesson("writing/c1/changing-workplace", "The changing workplace", .c1, .writing,
               focus: "discussing trends", speak: "How has your workplace changed in the last five years?",
               write: "Write a short article about how AI is changing a job you know."),
    ]

    /// Lessons for a level, with the next level up as stretch. LearnEnglish stops at C1,
    /// so from C1 the list adds authentic BBC and Guardian material.
    public static func lessons(for level: CEFRLevel, skill: LessonSkill? = nil) -> [ExternalLesson] {
        // C1 learners stretch into authentic C2 material; C2 learners keep C1 lessons for revision.
        let levels: Set<CEFRLevel> = level >= .c1 ? [.c1, .c2] : [level, level.next ?? level]
        return all.filter { levels.contains($0.level) && (skill == nil || $0.skill == skill) }
            .sorted { ($0.level, $0.skill.rawValue, $0.title) < ($1.level, $1.skill.rawValue, $1.title) }
    }

    public static func lesson(id: String) -> ExternalLesson? {
        all.first { $0.id == id }
    }
}

// MARK: - Follow-up questions

public enum AnswerMode: String, Codable, CaseIterable, Sendable {
    case spoken, written

    public var title: String {
        switch self {
        case .spoken: "Speak"
        case .written: "Write"
        }
    }
}

/// A question SpeakBetter asks after a lesson. Always original wording.
public struct FollowUpQuestion: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: String
    public var lessonID: String
    public var prompt: String
    public var mode: AnswerMode
    public var focus: String
    public var focusKeywords: [String]
    public var level: CEFRLevel
    public var source: FeedbackSource

    public init(id: String, lessonID: String, prompt: String, mode: AnswerMode, focus: String, focusKeywords: [String],
                level: CEFRLevel, source: FeedbackSource) {
        self.id = id
        self.lessonID = lessonID
        self.prompt = prompt
        self.mode = mode
        self.focus = focus
        self.focusKeywords = focusKeywords
        self.level = level
        self.source = source
    }

    public var context: AnswerContext {
        AnswerContext(prompt: prompt, focus: focus, focusKeywords: focusKeywords, mode: mode, level: level)
    }

    /// A spoken question becomes a practice scenario, so it uses the same recorder.
    public func asScenario(lessonTitle: String) -> Scenario {
        Scenario(id: "lesson.\(id)", category: .freeSpeech, title: lessonTitle, prompt: prompt,
                 tip: "Try to use \(focus).", suggestedSeconds: LevelTips.suggestedSeconds(for: level),
                 level: level, focus: focus, origin: .lessonFollowUp(lessonID: lessonID))
    }
}

public protocol FollowUpQuestionProvider: Sendable {
    func questions(for lesson: ExternalLesson, level: CEFRLevel) async throws -> [FollowUpQuestion]
}

/// The catalogue's own questions: one to speak and one to write.
public struct CatalogueFollowUpProvider: FollowUpQuestionProvider {
    public init() {}

    public func questions(for lesson: ExternalLesson, level: CEFRLevel) async throws -> [FollowUpQuestion] {
        [
            FollowUpQuestion(id: lesson.id + ".speak", lessonID: lesson.id, prompt: lesson.speakingQuestion, mode: .spoken,
                             focus: lesson.focus, focusKeywords: lesson.focusKeywords, level: level, source: .builtInRules),
            FollowUpQuestion(id: lesson.id + ".write", lessonID: lesson.id, prompt: lesson.writingQuestion, mode: .written,
                             focus: lesson.focus, focusKeywords: lesson.focusKeywords, level: level, source: .builtInRules),
        ]
    }
}

/// Model output for follow-up questions, before checking.
public struct FollowUpDraft: Equatable, Sendable {
    public var prompt: String
    public var mode: String

    public init(prompt: String, mode: String) {
        self.prompt = prompt
        self.mode = mode
    }

    public static func validated(_ drafts: [FollowUpDraft], lesson: ExternalLesson, level: CEFRLevel) throws -> [FollowUpQuestion] {
        let questions = drafts.prefix(4).enumerated().compactMap { index, draft -> FollowUpQuestion? in
            let prompt = draft.prompt.trimmingCharacters(in: .whitespacesAndNewlines)
            let words = SpeechMetricsCalculator.words(in: prompt).count
            guard words >= 4, words <= 60 else { return nil }
            let mode: AnswerMode = draft.mode.lowercased().hasPrefix("writ") ? .written : .spoken
            return FollowUpQuestion(id: "\(lesson.id).ai.\(index)", lessonID: lesson.id, prompt: prompt, mode: mode,
                                    focus: lesson.focus, focusKeywords: lesson.focusKeywords, level: level, source: .onDeviceModel)
        }
        guard !questions.isEmpty else { throw LanguageModelError.invalidResponse }
        return questions
    }
}

// MARK: - Progress

/// How the learner felt the LearnEnglish exercises went. Their site's scores can't be read.
public enum SelfRating: String, Codable, CaseIterable, Sendable {
    case mostlyRight, aboutHalf, foundItHard

    public var title: String {
        switch self {
        case .mostlyRight: "Got most right"
        case .aboutHalf: "About half"
        case .foundItHard: "Found it hard"
        }
    }

    public var rubric: RubricLevel {
        switch self {
        case .mostlyRight: .strong
        case .aboutHalf: .developing
        case .foundItHard: .needsPractice
        }
    }
}

public struct LessonCompletion: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var lessonID: String
    public var date: Date
    public var rating: SelfRating?

    public init(id: UUID = UUID(), lessonID: String, date: Date, rating: SelfRating?) {
        self.id = id
        self.lessonID = lessonID
        self.date = date
        self.rating = rating
    }
}

public protocol LessonProgressRepository: Sendable {
    func completions() async throws -> [LessonCompletion]
    func saveCompletion(_ completion: LessonCompletion) async throws
}

public protocol PracticeResultRepository: Sendable {
    func saveResult(_ result: PracticeResult) async throws
    /// Most recent first.
    func results(limit: Int) async throws -> [PracticeResult]
}
