#if canImport(SwiftUI)
import SwiftUI
import DesignSystem

/// Corrections and natural British expressions. For now it shows the plan's
/// examples; the learner's own corrections arrive with coaching in phase 3.
struct MyEnglishView: View {
    let viewModel: MyEnglishViewModel
    private let columns = [GridItem(.adaptive(minimum: 300), spacing: Spacing.m, alignment: .top)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                SectionHeader(viewModel.title, subtitle: viewModel.subtitle)
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
                    ForEach(viewModel.cards) { card in
                        ExpressionCard(card: card)
                    }
                }
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(AppTab.myEnglish.title)
    }
}

struct ExpressionCard: View {
    let card: MyEnglishViewModel.Card

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Label(card.original, systemImage: "arrow.uturn.backward")
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
                .accessibilityLabel("Instead of: \(card.original)")
            Label(card.alternative, systemImage: "checkmark.circle")
                .font(.headline)
                .foregroundStyle(Color.sbPrimary)
                .accessibilityLabel("Try: \(card.alternative)")
            Text(card.explanation)
                .font(.footnote)
                .foregroundStyle(Color.sbSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
            StatusBadge(card.stageTitle, symbol: "circle.dotted", tone: .neutral)
        }
        .sbCard()
    }
}

#Preview {
    NavigationStack { MyEnglishView(viewModel: MyEnglishViewModel()) }
}
#endif
