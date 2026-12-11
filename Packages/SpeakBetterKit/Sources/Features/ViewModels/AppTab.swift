import Foundation

/// The five tabs from the plan, in order. RootView builds the tab bar from these.
public enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case today, practice, learn, myEnglish, progress

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .today: "Today"
        case .practice: "Practice"
        case .learn: "Learn"
        case .myEnglish: "My English"
        case .progress: "Progress"
        }
    }

    public var symbolName: String {
        switch self {
        case .today: "sun.max"
        case .practice: "bubble.left.and.bubble.right"
        case .learn: "book"
        case .myEnglish: "text.badge.star"
        case .progress: "chart.line.uptrend.xyaxis"
        }
    }
}
