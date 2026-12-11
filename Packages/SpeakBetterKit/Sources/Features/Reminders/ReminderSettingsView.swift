#if canImport(SwiftUI)
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
import Domain
import DesignSystem

/// Reminder settings: a daily reminder at a chosen time, a nudge after a missed
/// day, and what to do if notifications are turned off. No logic lives here.
struct ReminderSettingsView: View {
    let viewModel: ReminderSettingsViewModel
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section {
                Toggle("Daily reminder", isOn: enabledBinding)
                if viewModel.showsOptions {
                    DatePicker("Time", selection: timeBinding, displayedComponents: .hourAndMinute)
                }
            } footer: {
                Text(viewModel.dailyExplanation)
            }

            if viewModel.showsOptions {
                Section {
                    Toggle("Nudge after a missed day", isOn: nudgeBinding)
                } footer: {
                    Text(viewModel.nudgeExplanation)
                }
            }

            if let message = viewModel.permissionMessage {
                Section {
                    Label(message, systemImage: viewModel.showsOpenSettings ? "bell.slash" : "bell.badge")
                        .foregroundStyle(Color.sbPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if viewModel.showsOpenSettings, let url = notificationSettingsURL {
                        Button("Open Settings") { openURL(url) }
                    }
                }
            }

            if let next = viewModel.nextReminderText {
                Section {
                    Label(next, systemImage: "bell")
                        .foregroundStyle(Color.sbSecondaryText)
                }
            }

            if let error = viewModel.errorMessage {
                Section {
                    Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                }
            }
        }
        .tint(Color.sbAccent)
        .navigationTitle("Reminders")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
        .task { await viewModel.load() }
        // Coming back from Settings may have changed the permission.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await viewModel.load() } }
        }
    }

    private var enabledBinding: Binding<Bool> {
        Binding(get: { viewModel.isEnabled }, set: { on in Task { await viewModel.setEnabled(on) } })
    }

    private var nudgeBinding: Binding<Bool> {
        Binding(get: { viewModel.nudgeAfterMissedDay }, set: { on in Task { await viewModel.setNudgeAfterMissedDay(on) } })
    }

    private var timeBinding: Binding<Date> {
        Binding(get: { viewModel.reminderTime }, set: { date in Task { await viewModel.setTime(date) } })
    }

    private var notificationSettingsURL: URL? {
        #if canImport(UIKit)
        URL(string: UIApplication.openNotificationSettingsURLString)
        #else
        nil
        #endif
    }
}

/// A bell in the navigation bar that opens reminder settings.
struct ReminderSettingsButton: ViewModifier {
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { isPresented = true } label: {
                    Label("Reminders", systemImage: "bell")
                }
            }
        }
    }
}

extension View {
    func reminderSettingsButton(isPresented: Binding<Bool>) -> some View {
        modifier(ReminderSettingsButton(isPresented: isPresented))
    }
}

#Preview {
    let factory = ViewModelFactory(dependencies: .preview())
    NavigationStack { ReminderSettingsView(viewModel: factory.makeReminderSettings()) }
}
#endif
