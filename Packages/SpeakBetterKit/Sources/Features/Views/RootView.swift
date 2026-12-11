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
            Tab(AppTab.today.title, systemImage: AppTab.today.symbolName) {
                NavigationStack { TodayView().scenarioDestination() }
            }
            Tab(AppTab.practice.title, systemImage: AppTab.practice.symbolName) {
                NavigationStack { PracticeView().scenarioDestination() }
            }
            Tab(AppTab.learn.title, systemImage: AppTab.learn.symbolName) {
                NavigationStack { LearnView() }
            }
            Tab(AppTab.myEnglish.title, systemImage: AppTab.myEnglish.symbolName) {
                NavigationStack { MyEnglishView() }
            }
            Tab(AppTab.progress.title, systemImage: AppTab.progress.symbolName) {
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
