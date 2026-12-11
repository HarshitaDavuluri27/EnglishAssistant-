#if canImport(SwiftUI)
import SwiftUI
import DesignSystem

/// Corrections and natural British expressions: the learner's own saved ones
/// first, then the plan's examples. Each can be heard in a British voice.
struct MyEnglishView: View {
    let viewModel: MyEnglishLibraryViewModel
    private let columns = [GridItem(.adaptive(minimum: 300), spacing: Spacing.m, alignment: .top)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                SectionHeader(viewModel.title, subtitle: viewModel.subtitle)
                if let error = viewModel.loadError {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(Color.sbSecondaryText)
                }
                ForEach(viewModel.sections) { section in
                    SectionHeader(section.title)
                    grid(section.cards, canDelete: true)
                }
                if viewModel.hasOwnExpressions {
                    SectionHeader(viewModel.ownSectionTitle)
                    grid(viewModel.ownCards, canDelete: true)
                }
                SectionHeader(viewModel.examplesSectionTitle)
                grid(viewModel.examples.cards, canDelete: false)
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(AppTab.myEnglish.title)
        .task { await viewModel.load() }
        .onDisappear { Task { await viewModel.stopListening() } }
    }

    private func grid(_ cards: [MyEnglishViewModel.Card], canDelete: Bool) -> some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
            ForEach(cards) { card in
                ExpressionCard(
                    card: card,
                    isSpeaking: viewModel.speakingCardID == card.id,
                    onListen: { Task { await viewModel.listen(to: card.id) } },
                    onDelete: canDelete ? { Task { await viewModel.delete(id: card.id) } } : nil
                )
            }
        }
    }
}

struct ExpressionCard: View {
    let card: MyEnglishViewModel.Card
    var isSpeaking = false
    var onListen: (() -> Void)? = nil
    var onDelete: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Label(card.original, systemImage: "arrow.uturn.backward")
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
                .accessibilityLabel(Strings.MyEnglish.insteadOf(card.original))
            Label(card.alternative, systemImage: "checkmark.circle")
                .font(.headline)
                .foregroundStyle(Color.sbPrimary)
                .accessibilityLabel(Strings.MyEnglish.tryText(card.alternative))
            Text(card.explanation)
                .font(.footnote)
                .foregroundStyle(Color.sbSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let source = card.sourceText {
                Text(source).font(.caption).foregroundStyle(Color.sbSecondaryText)
            }
            HStack {
                StatusBadge(card.stageTitle, symbol: "circle.dotted", tone: .neutral)
                Spacer()
                if let onListen {
                    Button(action: onListen) {
                        Label("Listen", systemImage: isSpeaking ? "speaker.wave.3.fill" : "speaker.wave.2")
                            .frame(minHeight: Layout.minimumTapTarget)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityHint(Strings.MyEnglish.readsTheBetterWordingIn)
                }
            }
        }
        .sbCard()
        .contextMenu {
            if let onDelete {
                Button(Strings.MyEnglish.removeFromMyEnglish, systemImage: "trash", role: .destructive, action: onDelete)
            }
        }
    }
}

#Preview {
    NavigationStack {
        MyEnglishView(viewModel: ViewModelFactory(dependencies: .preview()).makeMyEnglishLibrary())
    }
}
#endif
