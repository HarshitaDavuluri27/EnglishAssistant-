#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

extension AppDependencies {
    static let sharedPreview = AppDependencies.preview()
}

extension EnvironmentValues {
    @Entry var dependencies: AppDependencies = .sharedPreview
}

/// Lays children side by side when there is room (an unfolded iPhone Duo or landscape),
/// and stacks them on a regular iPhone screen.
struct AdaptiveStack<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let spacing: Double
    @ViewBuilder let content: () -> Content

    init(spacing: Double = Spacing.m, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }

    var body: some View {
        if sizeClass == .regular {
            HStack(alignment: .top, spacing: spacing, content: content)
        } else {
            VStack(alignment: .leading, spacing: spacing, content: content)
        }
    }
}

extension View {
    /// Wide screens get two columns, so allow more width than a single text column.
    func sbScreenWidth() -> some View {
        frame(maxWidth: 1_100).frame(maxWidth: .infinity)
    }

    /// Every tab can open a scenario.
    func scenarioDestination() -> some View {
        modifier(ScenarioDestination())
    }
}

private struct ScenarioDestination: ViewModifier {
    @Environment(\.dependencies) private var dependencies
    @Environment(AppModel.self) private var appModel

    func body(content: Content) -> some View {
        content.navigationDestination(for: Scenario.self) { scenario in
            PracticeSessionView(
                scenario: scenario,
                dependencies: dependencies,
                locale: appModel.profile.speechLocale
            )
        }
    }
}
#endif
