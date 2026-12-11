#if canImport(SwiftUI)
import SwiftUI
import DesignSystem

/// Placeholder for phase 4 (grammar, listening, quizzes). Lessons from the British
/// Council open at the original source; nothing is copied into the app.
struct LearnView: View {
    private struct Area: Identifiable {
        let id: String
        let title: String
        let detail: String
        let symbol: String
    }

    private let areas = [
        Area(id: "grammar", title: "Grammar", detail: "Short topics with instant answer checks.", symbol: "textformat"),
        Area(id: "listening", title: "Listening", detail: "British English audio with spoken or typed answers.", symbol: "ear"),
        Area(id: "vocabulary", title: "Vocabulary", detail: "Words and collocations from your own conversations.", symbol: "character.book.closed"),
        Area(id: "quizzes", title: "Quizzes", detail: "Original questions that link back to what you practised.", symbol: "checklist"),
    ]

    private let columns = [GridItem(.adaptive(minimum: 280), spacing: Spacing.m, alignment: .top)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
                    ForEach(areas) { area in
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Label(area.title, systemImage: area.symbol)
                                .font(.headline)
                                .foregroundStyle(Color.sbPrimary)
                            Text(area.detail)
                                .font(.subheadline)
                                .foregroundStyle(Color.sbSecondaryText)
                            StatusBadge("Coming soon", symbol: "clock", tone: .neutral)
                        }
                        .sbCard()
                        .accessibilityElement(children: .combine)
                    }
                }

                VStack(alignment: .leading, spacing: Spacing.s) {
                    SectionHeader("Trusted lessons", subtitle: "Free lessons from the British Council open on their website.")
                    Link(destination: URL(string: "https://learnenglish.britishcouncil.org/")!) {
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
        .navigationTitle("Learn")
    }
}

#Preview {
    NavigationStack { LearnView() }
}
#endif
