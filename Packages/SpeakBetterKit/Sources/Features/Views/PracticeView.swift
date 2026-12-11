#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

struct PracticeView: View {
    let viewModel: PracticeViewModel
    let generator: ScenarioGeneratorViewModel
    // Cards flow into more columns on wider screens.
    private let columns = [GridItem(.adaptive(minimum: 280), spacing: Spacing.m, alignment: .top)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                WritingEntryLink()
                ScenarioGeneratorCard(viewModel: generator)
                ForEach(viewModel.sections) { section in
                    let category = section.category
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        Label(category.title, systemImage: category.symbolName)
                            .font(.headline)
                            .foregroundStyle(Color.sbPrimary)
                            .accessibilityAddTraits(.isHeader)
                        Text(category.summary)
                            .font(.subheadline)
                            .foregroundStyle(Color.sbSecondaryText)
                        LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.s) {
                            ForEach(section.scenarios) { scenario in
                                NavigationLink(value: scenario) {
                                    ScenarioCard(scenario: scenario)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(AppTab.practice.title)
        .task { await generator.load() }
    }
}

/// Makes a fresh scenario on demand and offers to start it.
struct ScenarioGeneratorCard: View {
    @Bindable var viewModel: ScenarioGeneratorViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(viewModel.title, subtitle: viewModel.subtitle)
            Picker(Strings.Practice.kindOfSituation, selection: $viewModel.selectedCategory) {
                ForEach(viewModel.choices) { Text($0.title).tag($0.category) }
            }
            .pickerStyle(.menu)
            Text(viewModel.levelText).font(.footnote).foregroundStyle(Color.sbSecondaryText)

            if let scenario = viewModel.scenario {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    if let setting = scenario.setting {
                        Label(setting, systemImage: "mappin.and.ellipse")
                            .font(.subheadline)
                            .foregroundStyle(Color.sbSecondaryText)
                    }
                    Text("\u{201C}\(scenario.prompt)\u{201D}")
                        .font(.title3)
                        .foregroundStyle(Color.sbPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let note = scenario.culturalNote {
                        Label(note, systemImage: "cup.and.saucer")
                            .font(.footnote)
                            .foregroundStyle(Color.sbSecondaryText)
                    }
                    if let source = viewModel.sourceText {
                        Text(source).font(.caption).foregroundStyle(Color.sbSecondaryText)
                    }
                    NavigationLink(value: scenario) {
                        Label(Strings.Practice.startSpeaking, systemImage: "mic.fill")
                    }
                    .buttonStyle(.sbPrimary)
                }
            }
            if let error = viewModel.errorMessage {
                Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
            }
            Button {
                Task { await viewModel.generate() }
            } label: {
                if viewModel.isGenerating {
                    ProgressView()
                } else {
                    Label(viewModel.buttonTitle, systemImage: "sparkles")
                }
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.isGenerating)
            Text(viewModel.engineNote).font(.caption).foregroundStyle(Color.sbSecondaryText)
        }
        .sbCard()
    }
}

struct ScenarioCard: View {
    let scenario: Scenario

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Text(scenario.title).font(.headline).foregroundStyle(Color.sbPrimary)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Color.sbSecondaryText).accessibilityHidden(true)
            }
            Text(scenario.prompt)
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
        }
        .frame(minHeight: Layout.minimumTapTarget)
        .sbCard()
        .contentShape(Rectangle())
    }
}

#Preview {
    let factory = ViewModelFactory(dependencies: .preview())
    NavigationStack { PracticeView(viewModel: PracticeViewModel(), generator: factory.makeScenarioGenerator()).scenarioDestination() }
        .environment(\.viewModelFactory, factory)
}
#endif
