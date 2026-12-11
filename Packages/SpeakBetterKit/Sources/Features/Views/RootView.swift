#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// The app shell: five tabs. On a wide screen such as an unfolded iPhone Duo the
/// tab bar can turn into a sidebar, and screens switch to two-column layouts.
public struct RootView: View {
    @State private var appModel: AppModel
    private let dependencies: AppDependencies

    public init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _appModel = State(initialValue: AppModel(dependencies: dependencies))
    }

    public var body: some View {
        TabView {
            Tab("Today", systemImage: "sun.max") {
                NavigationStack { TodayView().scenarioDestination() }
            }
            Tab("Practice", systemImage: "bubble.left.and.bubble.right") {
                NavigationStack { PracticeView().scenarioDestination() }
            }
            Tab("Learn", systemImage: "book") {
                NavigationStack { LearnView() }
            }
            Tab("My English", systemImage: "text.badge.star") {
                NavigationStack { MyEnglishView() }
            }
            Tab("Progress", systemImage: "chart.line.uptrend.xyaxis") {
                NavigationStack { ProgressTabView() }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(Color.sbAccent)
        .environment(appModel)
        .environment(\.dependencies, dependencies)
        .task { await appModel.refresh() }
    }
}

#Preview {
    RootView(dependencies: .preview())
}
#endif
