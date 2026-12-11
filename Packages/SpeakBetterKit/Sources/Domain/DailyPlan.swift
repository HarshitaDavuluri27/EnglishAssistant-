import Foundation

public enum PlanActivity: String, Codable, Sendable {
    case conversation, grammar, listening, expressionRevision, correction, recall, writing

    public var title: String {
        switch self {
        case .conversation: "Conversation"
        case .grammar: "Grammar"
        case .listening: "Listening"
        case .expressionRevision: "Expression revision"
        case .correction: "One correction"
        case .recall: "Recall exercise"
        case .writing: "Writing"
        }
    }
}

public struct PlanItem: Codable, Equatable, Sendable {
    public var activity: PlanActivity
    public var minutes: Int

    public init(_ activity: PlanActivity, minutes: Int) {
        self.activity = activity
        self.minutes = minutes
    }
}

/// Builds the adjustable daily routine from the plan:
/// 5 min conversation, 3 min grammar, 5 min listening, 3 min expression revision.
/// A short day (10 minutes or less) is one conversation, one correction and one recall.
public enum DailyPlanBuilder {
    public static let standardMinutes = 16
    /// The shortest useful day: 3 minutes of conversation, one correction and one recall.
    public static let minimumMinutes = 7

    public static func plan(availableMinutes: Int) -> [PlanItem] {
        let minutes = max(availableMinutes, minimumMinutes)
        if minutes <= 10 {
            let conversation = minutes - 4
            return [PlanItem(.conversation, minutes: conversation), PlanItem(.correction, minutes: 2), PlanItem(.recall, minutes: 2)]
        }
        if minutes < standardMinutes {
            // Drop listening first, keep speaking at the centre of the day.
            let conversation = minutes - 6
            return [PlanItem(.conversation, minutes: conversation), PlanItem(.grammar, minutes: 3), PlanItem(.expressionRevision, minutes: 3)]
        }
        // Extra time goes to speaking.
        let extra = minutes - standardMinutes
        return [
            PlanItem(.conversation, minutes: 5 + extra),
            PlanItem(.grammar, minutes: 3),
            PlanItem(.listening, minutes: 5),
            PlanItem(.expressionRevision, minutes: 3),
        ]
    }

    /// Like `plan(availableMinutes:)`, but time beyond the standard 16 minutes goes to the
    /// skill that needs it most instead of always to speaking.
    public static func plan(availableMinutes: Int, focus: LanguageSkill) -> [PlanItem] {
        var items = plan(availableMinutes: availableMinutes)
        guard availableMinutes > standardMinutes else { return items }
        let extra = availableMinutes - standardMinutes
        switch focus {
        case .speaking:
            break
        case .listening:
            items[0].minutes -= extra
            items[2].minutes += extra
        case .writing:
            items[0].minutes -= extra
            items.insert(PlanItem(.writing, minutes: extra), at: 1)
        }
        return items
    }

    public static func totalMinutes(_ plan: [PlanItem]) -> Int {
        plan.reduce(0) { $0 + $1.minutes }
    }
}
