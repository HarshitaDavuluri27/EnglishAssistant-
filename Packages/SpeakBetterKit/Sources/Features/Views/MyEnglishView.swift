#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// Corrections and natural British expressions. For now it shows the plan's
/// examples; the learner's own corrections arrive with coaching in phase 3.
struct MyEnglishView: View {
    private let columns = [GridItem(.adaptive(minimum: 300), spacing: Spacing.m, alignment: .top)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                SectionHeader("Natural British English", subtitle: "Examples to get you started. Your own corrections will appear here.")
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
                    ForEach(NaturalEnglishExamples.all) { expression in
                        ExpressionCard(expression: expression)
                    }
                }
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle("My English")
    }
}

struct ExpressionCard: View {
    let expression: SavedExpression

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Label(expression.original, systemImage: "arrow.uturn.backward")
            .font(.subheadline)
            .foregroundStyle(Color.sbSecondaryText)
            .accessibilityLabel("Instead of: \(expression.original)")

            Label(expression.alternative, systemImage: "checkmark.circle")
                .font(.headline)
                .foregroundStyle(Color.sbPrimary)
                .accessibilityLabel("Try: \(expression.alternative)")

            Text(expression.explanation)
                .font(.footnote)
                .foregroundStyle(Color.sbSecondaryText)
                .fixedSize(horizontal: false, vertical: true)

            StatusBadge(expression.stage.title, symbol: "circle.dotted", tone: .neutral)
        }
        .sbCard()
    }
}

#Preview {
    NavigationStack { MyEnglishView() }
}
#endif
