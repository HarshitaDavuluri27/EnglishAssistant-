#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

struct TodayView: View {
    let viewModel: TodayViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                if let warning = viewModel.storageWarning {
                    Label(warning, systemImage: "exclamationmark.triangle")
                        .font(.subheadline)
                        .foregroundStyle(Color.sbPrimary)
                        .sbCard()
                }
                AdaptiveStack {
                    recommendedCard
                    planCard
                }
                if let error = viewModel.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                }
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(AppTab.today.title)
        .task { await viewModel.load() }
    }

    private var recommendedCard: some View {
        let scenario = viewModel.recommendedScenario
        return VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader("Next up", subtitle: scenario.category.title)
            Text(scenario.prompt)
                .font(.title3)
                .foregroundStyle(Color.sbPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(scenario.tip)
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
            NavigationLink(value: scenario) {
                Label("Start speaking", systemImage: "mic.fill")
            }
            .buttonStyle(.sbPrimary)
        }
        .sbCard()
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader("Today's plan", subtitle: viewModel.planSummary)
            ForEach(viewModel.planRows) { row in
                HStack {
                    Text(row.title).foregroundStyle(Color.sbPrimary)
                    Spacer()
                    Text(row.minutesText).foregroundStyle(Color.sbSecondaryText).monospacedDigit()
                }
                .frame(minHeight: Layout.minimumTapTarget)
                .accessibilityElement(children: .combine)
            }
            Divider()
            StatusBadge(viewModel.badge.text, symbol: viewModel.badge.symbolName, tone: viewModel.badge.isPositive ? .growth : .neutral)
        }
        .sbCard()
    }
}

#Preview {
    let factory = ViewModelFactory(dependencies: .preview())
    NavigationStack { TodayView(viewModel: factory.makeToday()).scenarioDestination() }
        .environment(\.viewModelFactory, factory)
}
#endif
