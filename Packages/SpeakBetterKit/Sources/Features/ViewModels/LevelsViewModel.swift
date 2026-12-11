import Foundation
import Observation
import Domain

/// Your levels: the working level for each skill, progress towards the next one,
/// the roadmap to the target (C2 by default), the suggested daily time and level checks.
@MainActor
@Observable
public final class LevelsViewModel {
    public struct SkillRow: Identifiable, Equatable, Sendable {
        public var skill: LanguageSkill
        public var title: String
        public var symbolName: String
        public var levelTitle: String
        public var level: CEFRLevel
        public var description: String
        /// 0...1 towards being ready for the next level.
        public var progress: Double
        public var progressText: String
        /// Shown with a button when the app suggests a change.
        public var suggestionText: String?
        public var suggestedLevel: CEFRLevel?
        public var id: String { skill.id }
    }

    public struct MilestoneRow: Identifiable, Equatable, Sendable {
        public var level: String
        public var whenText: String
        public var id: String { level }
    }

    public private(set) var rows: [SkillRow] = []
    public private(set) var milestones: [MilestoneRow] = []
    public private(set) var roadmapSummary = ""
    public private(set) var dailyTargetText = ""
    public private(set) var dailyMinutes = DailyPlanBuilder.standardMinutes
    public private(set) var suggestedDailyMinutes = DailyPlanBuilder.standardMinutes
    public private(set) var targetLevel: CEFRLevel = .c2
    public private(set) var focusSkillText = ""
    public private(set) var levelCheckDue = false
    public private(set) var needsLevelChoice = false
    public private(set) var errorMessage: String?

    public let estimateNote = "Estimates use the common guide of about 200 hours of guided practice per level. Everyone is different, so treat them as a rough plan, not a promise."
    public let choosableLevels: [CEFRLevel] = CEFRLevel.allCases
    public let targetChoices: [CEFRLevel] = [.b2, .c1, .c2]

    private let profiles: any ProfileRepository
    private let results: any PracticeResultRepository
    private let policy: LevelProgressPolicy
    private let checkSchedule: LevelCheckSchedule
    private let now: @Sendable () -> Date
    private let calendar: Calendar
    private var profile = LearningProfile.default
    private var history: [PracticeResult] = []

    public init(
        profiles: any ProfileRepository,
        results: any PracticeResultRepository,
        policy: LevelProgressPolicy = LevelProgressPolicy(),
        checkSchedule: LevelCheckSchedule = LevelCheckSchedule(),
        now: @escaping @Sendable () -> Date,
        calendar: Calendar
    ) {
        self.profiles = profiles
        self.results = results
        self.policy = policy
        self.checkSchedule = checkSchedule
        self.now = now
        self.calendar = calendar
        rebuild()
    }

    public func load() async {
        do {
            profile = try await profiles.loadProfile()
            history = try await results.results(limit: 500)
            errorMessage = nil
        } catch {
            errorMessage = "Your levels couldn't be loaded: \(error.localizedDescription)"
        }
        rebuild()
    }

    public func level(for skill: LanguageSkill) -> CEFRLevel { profile.level(for: skill) }

    public func setLevel(_ level: CEFRLevel, for skill: LanguageSkill) async {
        profile.skillLevels[skill] = level
        await save()
    }

    /// Sets every skill at once, for the first time the learner chooses.
    public func setAllLevels(_ level: CEFRLevel) async {
        for skill in LanguageSkill.allCases { profile.skillLevels[skill] = level }
        await save()
    }

    public func setTarget(_ level: CEFRLevel) async {
        profile.targetLevel = level
        await save()
    }

    public func setDailyMinutes(_ minutes: Int) async {
        profile.dailyMinutes = minutes
        await save()
    }

    public func useSuggestedDailyMinutes() async {
        await setDailyMinutes(suggestedDailyMinutes)
    }

    /// Accepts the app's suggestion to move a skill up or down.
    public func acceptSuggestion(for skill: LanguageSkill) async {
        guard let row = rows.first(where: { $0.skill == skill }), let level = row.suggestedLevel else { return }
        await setLevel(level, for: skill)
    }

    /// The learner has done the regular level check (and adjusted levels if they wished).
    public func completeLevelCheck() async {
        profile.lastLevelCheck = now()
        await save()
    }

    /// A short challenge pitched at the next level, for the level check.
    public var levelCheckScenario: Scenario {
        let speaking = profile.level(for: .speaking)
        let target = speaking.next ?? speaking
        return ScenarioCatalogue.all.first { $0.category == .challenge && ($0.level ?? .c1) >= target }
            ?? ScenarioCatalogue.all.first { $0.category == .challenge }
            ?? ScenarioCatalogue.all[0]
    }

    private func save() async {
        rebuild()
        do {
            try await profiles.saveProfile(profile)
            errorMessage = nil
        } catch {
            errorMessage = "Your change couldn't be saved: \(error.localizedDescription)"
        }
    }

    private func rebuild() {
        targetLevel = profile.targetLevel
        dailyMinutes = profile.dailyMinutes
        needsLevelChoice = !profile.hasChosenLevels
        levelCheckDue = profile.hasChosenLevels && checkSchedule.isDue(lastCheck: profile.lastLevelCheck, now: now(), calendar: calendar)

        var progressBySkill: [LanguageSkill: SkillProgress] = [:]
        rows = LanguageSkill.allCases.map { skill in
            let level = profile.level(for: skill)
            let progress = policy.progress(for: skill, at: level, results: history, calendar: calendar)
            progressBySkill[skill] = progress
            var suggestionText: String?
            var suggested: CEFRLevel?
            switch progress.suggestion {
            case .readyToMoveUp(let next) where level < profile.targetLevel:
                suggestionText = "You're consistently doing well. Ready to move up to \(next.rawValue)?"
                suggested = next
            case .considerEasierLevel(let previous):
                suggestionText = "This level feels tough at the moment. Practising at \(previous.rawValue) for a while could build confidence."
                suggested = previous
            default:
                break
            }
            let progressText = level >= profile.targetLevel
                ? "You've reached your \(profile.targetLevel.rawValue) goal"
                : "\(progress.goodResults) of \(progress.needed) recent tasks at Effective or better"
            return SkillRow(skill: skill, title: skill.title, symbolName: skill.symbolName, levelTitle: level.title, level: level,
                            description: LevelDescriptors.description(of: level, for: skill),
                            progress: level >= profile.targetLevel ? 1 : progress.fraction,
                            progressText: progressText, suggestionText: suggestionText, suggestedLevel: suggested)
        }

        // The roadmap follows the skill furthest from the target: that's what sets the pace.
        let focus = FocusSkillChooser.focusSkill(profile: profile, results: history)
        focusSkillText = "Extra time today goes to \(focus.title.lowercased()), your skill with the most room to grow."
        let lowest = LanguageSkill.allCases.map { profile.level(for: $0) }.min() ?? .b1
        let lowestSkill = LanguageSkill.allCases.first { profile.level(for: $0) == lowest } ?? .speaking
        let roadmap = LevelRoadmap(current: lowest, target: profile.targetLevel, dailyMinutes: profile.dailyMinutes,
                                   progressInCurrentLevel: progressBySkill[lowestSkill]?.fraction ?? 0)
        milestones = roadmap.milestones.map { MilestoneRow(level: $0.level.title, whenText: Self.duration(weeks: $0.weeksFromNow)) }
        if let last = roadmap.milestones.last {
            roadmapSummary = "At \(profile.dailyMinutes) minutes a day, \(profile.targetLevel.rawValue) is roughly \(Self.duration(weeks: last.weeksFromNow)) away."
        } else {
            roadmapSummary = "You've reached your \(profile.targetLevel.rawValue) goal. Keep practising to stay there, or set a higher one."
        }
        suggestedDailyMinutes = LevelRoadmap.suggestedDailyMinutes(for: lowest)
        if profile.dailyMinutes < suggestedDailyMinutes, let last = roadmap.milestones.last {
            let faster = LevelRoadmap(current: lowest, target: profile.targetLevel, dailyMinutes: suggestedDailyMinutes,
                                      progressInCurrentLevel: progressBySkill[lowestSkill]?.fraction ?? 0).milestones.last!
            dailyTargetText = "Suggested for \(lowest.rawValue): \(suggestedDailyMinutes) minutes a day. That brings \(profile.targetLevel.rawValue) closer, to about \(Self.duration(weeks: faster.weeksFromNow)) instead of \(Self.duration(weeks: last.weeksFromNow))."
        } else {
            dailyTargetText = "Your \(profile.dailyMinutes) minutes a day is a good amount for \(lowest.rawValue). Little and often beats long, rare sessions."
        }
    }

    /// "about 9 months", "about 2 years", "about 6 weeks".
    public static func duration(weeks: Int) -> String {
        if weeks < 9 { return "about \(max(weeks, 1)) week\(weeks == 1 ? "" : "s")" }
        let months = Int((Double(weeks) / 4.35).rounded())
        if months < 24 { return "about \(months) months" }
        let years = Double(months) / 12
        let rounded = (years * 2).rounded() / 2
        return rounded == rounded.rounded() ? "about \(Int(rounded)) years" : "about \(String(format: "%.1f", rounded)) years"
    }
}
