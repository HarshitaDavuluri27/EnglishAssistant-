#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// Saved attempts, newest first. Charts arrive in phase 6.
struct ProgressTabView: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        List {
            if appModel.recentSessions.isEmpty {
                ContentUnavailableView(
                    "No practice yet",
                    systemImage: "waveform",
                    description: Text("Your recordings and measurements will appear here after your first practice.")
                )
                .listRowBackground(Color.clear)
            } else {
                Section {
                    ForEach(appModel.recentSessions) { session in
                        SessionRow(session: session)
                    }
                    .onDelete { offsets in
                        let sessions = offsets.map { appModel.recentSessions[$0] }
                        Task {
                            for session in sessions { await appModel.delete(session) }
                        }
                    }
                } header: {
                    Text("Recent practice")
                } footer: {
                    Text("Recordings and transcripts stay on this iPhone. Swipe left to delete one.")
                }
            }
            if let error = appModel.loadError {
                Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
            }
        }
        .scrollContentBackground(.hidden)
        .sbScreenBackground()
        .navigationTitle("Progress")
        .task { await appModel.refresh() }
        .refreshable { await appModel.refresh() }
    }
}

private struct SessionRow: View {
    let session: PracticeSession

    private var title: String {
        ScenarioCatalogue.scenario(id: session.scenarioID)?.title ?? "Practice"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            HStack {
                Text(title).font(.headline).foregroundStyle(Color.sbPrimary)
                Spacer()
                Text(session.startedAt, format: .dateTime.day().month().hour().minute())
                    .font(.footnote)
                    .foregroundStyle(Color.sbSecondaryText)
            }
            HStack(spacing: Spacing.s) {
                Label(Formatters.duration(session.metrics.duration), systemImage: "timer")
                if let wpm = session.metrics.wordsPerMinute {
                    Label("\(Int(wpm)) wpm", systemImage: "speedometer")
                }
                if session.transcript == nil {
                    Label("No transcript", systemImage: "text.badge.xmark")
                }
            }
            .font(.footnote)
            .foregroundStyle(Color.sbSecondaryText)
        }
        .frame(minHeight: Layout.minimumTapTarget)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack { ProgressTabView() }
        .environment(AppModel(dependencies: .preview()))
}
#endif
