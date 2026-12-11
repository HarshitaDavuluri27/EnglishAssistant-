#if canImport(SwiftUI)
import SwiftUI
import DesignSystem

/// The learner's saved mistakes and expressions, then natural British examples.
struct MyEnglishView: View {
    let viewModel: MyEnglishViewModel
    let library: MyEnglishLibraryViewModel
    private let columns = [GridItem(.adaptive(minimum: 300), spacing: Spacing.m, alignment: .top)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                if let error = library.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                }
                if library.isEmpty {
                    Text(library.emptyText)
                        .font(.subheadline)
                        .foregroundStyle(Color.sbSecondaryText)
                        .sbCard()
                }
                ForEach(library.sections) { section in
                    SectionHeader(section.title)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
                        ForEach(section.cards) { card in
                            ExpressionCard(card: card)
                                .contextMenu {
                                    Button("Delete", systemImage: "trash", role: .destructive) {
                                        Task { await library.delete(id: card.id) }
                                    }
                                }
                        }
                    }
                }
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
        .task { await library.load() }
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
            if let source = card.sourceText {
                Text(source).font(.caption).foregroundStyle(Color.sbSecondaryText)
            }
            StatusBadge(card.stageTitle, symbol: "circle.dotted", tone: .neutral)
        }
        .sbCard()
    }
}

#Preview {
    NavigationStack {
        MyEnglishView(viewModel: MyEnglishViewModel(), library: MyEnglishLibraryViewModel(repository: InMemoryMyEnglishRepository()))
    }
}
#endif
