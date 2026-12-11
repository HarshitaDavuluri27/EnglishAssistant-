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
            SectionHeader("Your path to \(viewModel.targetLevel.rawValue)", subtitle: viewModel.roadmapSummary)
            if viewModel.needsLevelChoice {
                Text("Choose your current level for speaking, listening and writing so practice is pitched right.")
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
                        .accessibilityLabel("\(row.title) progress towards the next level")
                        .accessibilityValue(row.progressText)
                }
            }
            if viewModel.levelCheckDue {
                StatusBadge("Time for your monthly level check", symbol: "checkmark.seal", tone: .improve)
            }
            Button(action: onOpen) {
                Label(viewModel.needsLevelChoice ? "Set your levels" : "Levels and goal", systemImage: "chart.bar.xaxis")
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
                Section("Where are you now?") {
                    Text("Pick the level that feels right. You can change each skill separately below.")
                        .font(.subheadline)
                        .foregroundStyle(Color.sbSecondaryText)
                    Picker("All skills", selection: Binding(
                        get: { viewModel.level(for: .speaking) },
                        set: { level in Task { await viewModel.setAllLevels(level) } }
                    )) {
                        ForEach(viewModel.choosableLevels, id: \.self) { Text($0.title).tag($0) }
                    }
                }
            }

            ForEach(viewModel.rows) { row in
                Section {
                    Picker("Working level", selection: Binding(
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
                        Button("Change to \(level.rawValue)") { Task { await viewModel.acceptSuggestion(for: row.skill) } }
                    }
                } header: {
                    Label(row.title, systemImage: row.symbolName)
                }
            }

            Section {
                Picker("Goal", selection: Binding(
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
                Text("Roadmap")
            }

            Section {
                Stepper("\(viewModel.dailyMinutes) minutes a day", value: Binding(
                    get: { viewModel.dailyMinutes },
                    set: { minutes in Task { await viewModel.setDailyMinutes(minutes) } }
                ), in: DailyPlanBuilder.minimumMinutes...60)
                Text(viewModel.dailyTargetText).font(.subheadline)
                if viewModel.dailyMinutes != viewModel.suggestedDailyMinutes {
                    Button("Use \(viewModel.suggestedDailyMinutes) minutes") { Task { await viewModel.useSuggestedDailyMinutes() } }
                }
                Text(viewModel.focusSkillText).font(.footnote).foregroundStyle(Color.sbSecondaryText)
            } header: {
                Text("How much to practise")
            }

            Section {
                Text("Every four weeks, try a short challenge one level up and check your levels still feel right.")
                    .font(.subheadline)
                NavigationLink(value: viewModel.levelCheckScenario) {
                    Label("Try a challenge one level up", systemImage: "mountain.2")
                }
                Button(viewModel.levelCheckDue ? "Mark this month's check as done" : "Check done") {
                    Task { await viewModel.completeLevelCheck() }
                }
            } header: {
                Text("Level check")
            }

            if let error = viewModel.errorMessage {
                Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
            }
        }
        .navigationTitle("Levels and goal")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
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
