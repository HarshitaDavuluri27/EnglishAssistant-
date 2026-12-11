#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// Saved attempts, newest first. Charts arrive in phase 6.
struct ProgressTabView: View {
    let viewModel: ProgressViewModel

    var body: some View {
        List {
            if viewModel.isEmpty {
                ContentUnavailableView(
                    "No practice yet",
                    systemImage: "waveform",
                    description: Text("Your recordings and measurements will appear here after your first practice.")
                )
                .listRowBackground(Color.clear)
            } else {
                Section {
                    ForEach(viewModel.rows) { row in
                        SessionRow(row: row)
                    }
                    .onDelete { offsets in
                        Task { await viewModel.delete(at: offsets) }
                    }
                } header: {
                    Text("Recent practice")
                } footer: {
                    Text("Recordings and transcripts stay on this iPhone. Swipe left to delete one.")
                }
            }
            if let error = viewModel.errorMessage {
                Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
            }
        }
        .scrollContentBackground(.hidden)
        .sbScreenBackground()
        .navigationTitle(AppTab.progress.title)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }
}

private struct SessionRow: View {
    let row: ProgressViewModel.Row

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            HStack {
                Text(row.title).font(.headline).foregroundStyle(Color.sbPrimary)
                Spacer()
                Text(row.date, format: .dateTime.day().month().hour().minute())
                    .font(.footnote)
                    .foregroundStyle(Color.sbSecondaryText)
            }
            HStack(spacing: Spacing.s) {
                Label(row.durationText, systemImage: "timer")
                if let pace = row.paceText {
                    Label(pace, systemImage: "speedometer")
                }
                if !row.hasTranscript {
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
    NavigationStack { ProgressTabView(viewModel: ViewModelFactory(dependencies: .preview()).makeProgress()) }
}
#endif
