#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// A compact card for Today: levels, progress and the time to the goal.
struct LevelsSummaryCard: View {
    let viewModel: LevelsViewModel
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(Strings.Levels.yourPathTo(viewModel.targetLevel.rawValue), subtitle: viewModel.roadmapSummary)
            if viewModel.needsLevelChoice {
                Text(Strings.Levels.chooseYourCurrentLevelFor)
                    .font(.subheadline)
                    .foregroundStyle(Color.sbSecondaryText)
            }
            ForEach(viewModel.rows) { row in
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HStack {
                        Label(row.title, systemImage: row.symbolName).foregroundStyle(Color.sbPrimary)
                        Spacer()
                        Text(row.levelTitle).foregroundStyle(Color.sbSecondaryText)
                    }
                    .font(.subheadline)
                    ProgressView(value: row.progress)
                        .tint(Color.sbGrowth)
                        .accessibilityLabel(Strings.Levels.progressTowardsTheNextLevel(row.title))
                        .accessibilityValue(row.progressText)
                }
            }
            if viewModel.levelCheckDue {
                StatusBadge(Strings.Levels.timeForYourMonthlyLevel, symbol: "checkmark.seal", tone: .improve)
            }
            Button(action: onOpen) {
                Label(viewModel.needsLevelChoice ? Strings.Levels.setYourLevels : Strings.Levels.levelsAndGoal, systemImage: "chart.bar.xaxis")
            }
            .buttonStyle(.sbPrimary)
        }
        .sbCard()
    }
}

/// The full levels screen: choose levels, see progress and the roadmap, set daily time.
struct LevelsView: View {
    let viewModel: LevelsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            if viewModel.needsLevelChoice {
                Section(Strings.Levels.whereAreYouNow) {
                    Text(Strings.Levels.pickTheLevelThatFeels)
                        .font(.subheadline)
                        .foregroundStyle(Color.sbSecondaryText)
                    Picker(Strings.Levels.allSkills, selection: Binding(
                        get: { viewModel.level(for: .speaking) },
                        set: { level in Task { await viewModel.setAllLevels(level) } }
                    )) {
                        ForEach(viewModel.choosableLevels, id: \.self) { Text($0.title).tag($0) }
                    }
                }
            }

            ForEach(viewModel.rows) { row in
                Section {
                    Picker(Strings.Levels.workingLevel, selection: Binding(
                        get: { row.level },
                        set: { level in Task { await viewModel.setLevel(level, for: row.skill) } }
                    )) {
                        ForEach(viewModel.choosableLevels, id: \.self) { Text($0.title).tag($0) }
                    }
                    Text(row.description)
                        .font(.footnote)
                        .foregroundStyle(Color.sbSecondaryText)
                    ProgressView(value: row.progress) { Text(row.progressText).font(.footnote) }
                        .tint(Color.sbGrowth)
                    if let suggestion = row.suggestionText, let level = row.suggestedLevel {
                        Text(suggestion).font(.subheadline)
                        Button(Strings.Levels.changeTo(level.rawValue)) { Task { await viewModel.acceptSuggestion(for: row.skill) } }
                    }
                } header: {
                    Label(row.title, systemImage: row.symbolName)
                }
            }

            Section {
                Picker(Strings.Levels.goal, selection: Binding(
                    get: { viewModel.targetLevel },
                    set: { level in Task { await viewModel.setTarget(level) } }
                )) {
                    ForEach(viewModel.targetChoices, id: \.self) { Text($0.title).tag($0) }
                }
                ForEach(viewModel.milestones) { milestone in
                    HStack {
                        Text(milestone.level)
                        Spacer()
                        Text(milestone.whenText).foregroundStyle(Color.sbSecondaryText)
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(viewModel.roadmapSummary).font(.subheadline)
                Text(viewModel.estimateNote).font(.footnote).foregroundStyle(Color.sbSecondaryText)
            } header: {
                Text(Strings.Levels.roadmap)
            }

            Section {
                Stepper(Strings.Levels.minutesADay(viewModel.dailyMinutes), value: Binding(
                    get: { viewModel.dailyMinutes },
                    set: { minutes in Task { await viewModel.setDailyMinutes(minutes) } }
                ), in: DailyPlanBuilder.minimumMinutes...60)
                Text(viewModel.dailyTargetText).font(.subheadline)
                if viewModel.dailyMinutes != viewModel.suggestedDailyMinutes {
                    Button(Strings.Levels.useMinutes(viewModel.suggestedDailyMinutes)) { Task { await viewModel.useSuggestedDailyMinutes() } }
                }
                Text(viewModel.focusSkillText).font(.footnote).foregroundStyle(Color.sbSecondaryText)
            } header: {
                Text(Strings.Levels.howMuchToPractise)
            }

            Section {
                Text(Strings.Levels.everyFourWeeksTryA)
                    .font(.subheadline)
                NavigationLink(value: viewModel.levelCheckScenario) {
                    Label(Strings.Levels.tryAChallengeOneLevel, systemImage: "mountain.2")
                }
                Button(viewModel.levelCheckDue ? Strings.Levels.markThisMonthsCheckAs : Strings.Levels.checkDone) {
                    Task { await viewModel.completeLevelCheck() }
                }
            } header: {
                Text(Strings.Levels.levelCheck)
            }

            if let error = viewModel.errorMessage {
                Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
            }
        }
        .navigationTitle(Strings.Levels.levelsAndGoal)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(Strings.Levels.done) { dismiss() }
            }
        }
        .task { await viewModel.load() }
    }
}

#Preview {
    let factory = ViewModelFactory(dependencies: .preview())
    NavigationStack { LevelsView(viewModel: factory.makeLevels()).scenarioDestination() }
        .environment(\.viewModelFactory, factory)
}
#endif
