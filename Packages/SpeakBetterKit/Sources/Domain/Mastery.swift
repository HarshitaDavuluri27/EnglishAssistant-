import Foundation

/// New → guided repetition → independent recall → application → mastered.
public enum MasteryStage: Int, Codable, CaseIterable, Comparable, Sendable {
    case new, guidedRepetition, independentRecall, application, mastered

    public static func < (lhs: MasteryStage, rhs: MasteryStage) -> Bool { lhs.rawValue < rhs.rawValue }

    public var title: String {
        switch self {
        case .new: "New"
        case .guidedRepetition: "Practising"
        case .independentRecall: "Recalling"
        case .application: "Using"
        case .mastered: "Mastered"
        }
    }
}

public enum ExpressionUseMode: String, Codable, Sendable {
    /// Read aloud or repeated after the model voice. Never evidence of mastery.
    case guidedRepetition
    /// Produced from memory when the wording was hidden.
    case recall
    /// Used without a prompt in a new conversation.
    case unprompted
}

public struct ExpressionUse: Codable, Equatable, Sendable {
    public var sessionID: UUID
    public var date: Date
    public var mode: ExpressionUseMode
    public var wasCorrect: Bool

    public init(sessionID: UUID, date: Date, mode: ExpressionUseMode, wasCorrect: Bool) {
        self.sessionID = sessionID
        self.date = date
        self.mode = mode
        self.wasCorrect = wasCorrect
    }
}

/// Provisional rule from the plan: at least three correct unprompted uses in
/// different sessions, with at least one on a later day (a later review).
public struct MasteryEvaluator: Sendable {
    public var requiredUnpromptedUses = 3
    public var calendar: Calendar

    public init(calendar: Calendar = Calendar(identifier: .gregorian)) {
        self.calendar = calendar
    }

    public func stage(for uses: [ExpressionUse]) -> MasteryStage {
        let correct = uses.filter(\.wasCorrect)
        let unprompted = correct.filter { $0.mode == .unprompted }
        let distinctSessions = Set(unprompted.map(\.sessionID))
        let distinctDays = Set(unprompted.map { calendar.startOfDay(for: $0.date) })

        if distinctSessions.count >= requiredUnpromptedUses, distinctDays.count >= 2 {
            return .mastered
        }
        if !unprompted.isEmpty { return .application }
        if correct.contains(where: { $0.mode == .recall }) { return .independentRecall }
        if !uses.isEmpty { return .guidedRepetition }
        return .new
    }
}
