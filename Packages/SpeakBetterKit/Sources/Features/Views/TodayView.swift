#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

struct TodayView: View {
    let viewModel: TodayViewModel
    let levels: LevelsViewModel
    @State private var showsLevels = false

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
                LevelsSummaryCard(viewModel: levels) { showsLevels = true }
                if let error = viewModel.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                }
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(AppTab.today.title)
        .task {
            await viewModel.load()
            await levels.load()
        }
        .sheet(isPresented: $showsLevels, onDismiss: {
            Task {
                await viewModel.load()
                await levels.load()
            }
        }, content: {
            NavigationStack { LevelsView(viewModel: levels).scenarioDestination() }
        })
    }

    private var recommendedCard: some View {
        let scenario = viewModel.recommendedScenario
        return VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(Strings.Today.nextUp, subtitle: scenario.category.title)
            Text(scenario.prompt)
                .font(.title3)
                .foregroundStyle(Color.sbPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(scenario.tip)
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
            NavigationLink(value: scenario) {
                Label(Strings.Today.startSpeaking, systemImage: "mic.fill")
            }
            .buttonStyle(.sbPrimary)
        }
        .sbCard()
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(Strings.Today.todaysPlan, subtitle: viewModel.planSummary)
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
    NavigationStack { TodayView(viewModel: factory.makeToday(), levels: factory.makeLevels()).scenarioDestination() }
        .environment(\.viewModelFactory, factory)
}
#endif
