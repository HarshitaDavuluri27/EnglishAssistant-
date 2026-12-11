#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// The app shell: five tabs, each with its own view model. On a wide screen such
/// as an unfolded iPhone Duo the tab bar can turn into a sidebar.
public struct RootView: View {
    private let factory: ViewModelFactory
    @State private var today: TodayViewModel
    @State private var progress: ProgressViewModel
    @State private var myEnglishLibrary: MyEnglishLibraryViewModel
    @State private var levels: LevelsViewModel
    @State private var generator: ScenarioGeneratorViewModel
    @State private var reminders: ReminderSettingsViewModel
    @State private var showsReminders = false
    @Environment(\.scenePhase) private var scenePhase

    public init(dependencies: AppDependencies) {
        let factory = ViewModelFactory(dependencies: dependencies)
        self.factory = factory
        _today = State(initialValue: factory.makeToday())
        _progress = State(initialValue: factory.makeProgress())
        _myEnglishLibrary = State(initialValue: factory.makeMyEnglishLibrary())
        _levels = State(initialValue: factory.makeLevels())
        _generator = State(initialValue: factory.makeScenarioGenerator())
        _reminders = State(initialValue: factory.makeReminderSettings())
    }

    public var body: some View {
        TabView {
            Tab(AppTab.today.title, systemImage: AppTab.today.symbolName) {
                NavigationStack { TodayView(viewModel: today, levels: levels).scenarioDestination().reminderSettingsButton(isPresented: $showsReminders) }
            }
            Tab(AppTab.practice.title, systemImage: AppTab.practice.symbolName) {
                NavigationStack { PracticeView(viewModel: factory.makePractice(), generator: generator).scenarioDestination() }
            }
            Tab(AppTab.learn.title, systemImage: AppTab.learn.symbolName) {
                NavigationStack { LearnView(viewModel: factory.makeLearn()) }
            }
            Tab(AppTab.myEnglish.title, systemImage: AppTab.myEnglish.symbolName) {
                NavigationStack { MyEnglishView(viewModel: factory.makeMyEnglish(), library: myEnglishLibrary) }
            }
            Tab(AppTab.progress.title, systemImage: AppTab.progress.symbolName) {
                NavigationStack { ProgressTabView(viewModel: progress) }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(Color.sbAccent)
        .environment(\.viewModelFactory, factory)
        // Today reloads afterwards so it never saves an out-of-date profile over the new settings.
        .sheet(isPresented: $showsReminders, onDismiss: { Task { await today.load() } }) {
            NavigationStack { ReminderSettingsView(viewModel: reminders) }
        }
        // Re-plan reminders on launch and whenever the app comes back: the day may have changed.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { Task { await reminders.appBecameActive() } }
        }
    }
}

#Preview {
    RootView(dependencies: .preview())
}
#endif
