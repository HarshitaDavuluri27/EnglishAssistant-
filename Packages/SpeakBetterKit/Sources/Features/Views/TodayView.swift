#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

struct TodayView: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                if let warning = appModel.dependencies.storageWarning {
                    Label(warning, systemImage: "exclamationmark.triangle")
                        .font(.subheadline)
                        .foregroundStyle(Color.sbPrimary)
                        .sbCard()
                }
                AdaptiveStack {
                    recommendedCard
                    planCard
                }
                if let error = appModel.loadError {
                    Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                }
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle("Today")
        .task { await appModel.refresh() }
    }

    private var recommendedCard: some View {
        let scenario = appModel.recommendedScenario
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
            SectionHeader("Today's plan", subtitle: "\(DailyPlanBuilder.totalMinutes(appModel.todayPlan)) minutes")
            ForEach(Array(appModel.todayPlan.enumerated()), id: \.offset) { _, item in
                HStack {
                    Text(item.activity.title).foregroundStyle(Color.sbPrimary)
                    Spacer()
                    Text("\(item.minutes) min").foregroundStyle(Color.sbSecondaryText).monospacedDigit()
                }
                .frame(minHeight: Layout.minimumTapTarget)
                .accessibilityElement(children: .combine)
            }
            Divider()
            if appModel.sessionsToday > 0 {
                StatusBadge("\(appModel.sessionsToday) practised today", symbol: "checkmark.circle", tone: .growth)
            } else {
                StatusBadge("Nothing practised yet today", symbol: "circle.dashed", tone: .neutral)
            }
        }
        .sbCard()
    }
}

#Preview {
    NavigationStack { TodayView().scenarioDestination() }
        .environment(AppModel(dependencies: .preview()))
}
#endif
