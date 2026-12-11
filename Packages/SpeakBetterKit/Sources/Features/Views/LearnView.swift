#if canImport(SwiftUI)
import SwiftUI
import DesignSystem

/// Placeholder for phase 4 (grammar, listening, quizzes). Lessons from the British
/// Council open at the original source; nothing is copied into the app.
struct LearnView: View {
    let viewModel: LearnViewModel
    private let columns = [GridItem(.adaptive(minimum: 280), spacing: Spacing.m, alignment: .top)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
                    ForEach(viewModel.areas) { area in
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Label(area.title, systemImage: area.symbolName)
                                .font(.headline)
                                .foregroundStyle(Color.sbPrimary)
                            Text(area.detail)
                                .font(.subheadline)
                                .foregroundStyle(Color.sbSecondaryText)
                            if !area.isAvailable {
                                StatusBadge("Coming soon", symbol: "clock", tone: .neutral)
                            }
                        }
                        .sbCard()
                        .accessibilityElement(children: .combine)
                    }
                }

                VStack(alignment: .leading, spacing: Spacing.s) {
                    SectionHeader(viewModel.lessonsTitle, subtitle: viewModel.lessonsSubtitle)
                    Link(destination: viewModel.lessonsURL) {
                        Label("Open LearnEnglish", systemImage: "safari")
                    }
                    .buttonStyle(.sbPrimary)
                }
                .sbCard()
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(AppTab.learn.title)
    }
}

#Preview {
    NavigationStack { LearnView(viewModel: LearnViewModel()) }
}
#endif
