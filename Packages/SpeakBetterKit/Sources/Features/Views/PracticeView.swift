#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

struct PracticeView: View {
    let viewModel: PracticeViewModel
    // Cards flow into more columns on wider screens.
    private let columns = [GridItem(.adaptive(minimum: 280), spacing: Spacing.m, alignment: .top)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                WritingEntryLink()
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
    NavigationStack { PracticeView(viewModel: PracticeViewModel()).scenarioDestination() }
        .environment(\.viewModelFactory, ViewModelFactory(dependencies: .preview()))
}
#endif
