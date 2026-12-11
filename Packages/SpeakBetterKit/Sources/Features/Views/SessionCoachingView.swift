#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// Coaching under the report: conversation feedback or a grammar check.
struct SessionCoachingView: View {
    let viewModel: SessionCoachingViewModel

    var body: some View {
        switch viewModel.state {
        case .notNeeded:
            EmptyView()
        case .working:
            HStack(spacing: Spacing.s) {
                ProgressView()
                Text(Strings.Coaching.lookingAtHowTheConversation).foregroundStyle(Color.sbSecondaryText)
            }
            .font(.subheadline)
            .sbCard()
        case .unavailable(let message):
            Label(message, systemImage: "info.circle")
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
                .sbCard()
        case .conversation(let p):
            ConversationFeedbackCard(presentation: p)
        case .answer(let p):
            AnswerFeedbackCard(presentation: p)
        }
    }
}

struct ConversationFeedbackCard: View {
    let presentation: ConversationPresentation

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(Strings.Coaching.conversation, subtitle: Strings.Coaching.didYourAnswerGiveThem)
            StatusBadge(presentation.ratingTitle, symbol: presentation.ratingIsPositive ? "checkmark.circle" : "arrow.up.circle",
                        tone: presentation.ratingIsPositive ? .growth : .improve)
            Label(presentation.questionsText, systemImage: "questionmark.bubble").font(.subheadline)
            Label(presentation.detailText, systemImage: "sparkle.magnifyingglass").font(.subheadline)

            ForEach(presentation.strengths, id: \.self) { strength in
                Label(strength, systemImage: "hand.thumbsup").font(.subheadline).foregroundStyle(Color.sbPrimary)
            }

            ForEach(presentation.moments) { moment in
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(moment.title).font(.headline).foregroundStyle(Color.sbPrimary)
                    if let quote = moment.quote {
                        Text(Strings.Coaching.youSaid(quote)).font(.subheadline).italic()
                    }
                    Text(moment.explanation).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
                    Label(moment.betterExample, systemImage: "lightbulb").font(.subheadline).foregroundStyle(Color.sbPrimary)
                }
                .accessibilityElement(children: .combine)
            }

            if let reply = presentation.betterReply {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(Strings.Coaching.aReplyThatKeepsIt).font(.headline).foregroundStyle(Color.sbPrimary)
                    Text(reply).font(.body).textSelection(.enabled)
                }
            }
            Label(Strings.Coaching.nextTry(presentation.retryFocus), systemImage: "arrow.counterclockwise")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.sbPrimary)
            Text(presentation.sourceText).font(.caption).foregroundStyle(Color.sbSecondaryText)
        }
        .sbCard()
    }
}

struct AnswerFeedbackCard: View {
    let presentation: AnswerPresentation

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(Strings.Coaching.yourEnglish, subtitle: Strings.Coaching.grammarAndWordChoice)
            StatusBadge(presentation.ratingTitle, symbol: presentation.ratingIsPositive ? "checkmark.circle" : "arrow.up.circle",
                        tone: presentation.ratingIsPositive ? .growth : .improve)
            if let focus = presentation.focusText {
                Label(focus, systemImage: "target").font(.subheadline)
            }
            if !presentation.comment.isEmpty {
                Text(presentation.comment).font(.subheadline)
            }
            ForEach(presentation.corrections) { row in
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(row.kind).font(.caption.weight(.semibold)).foregroundStyle(Color.sbSecondaryText)
                    Text("\u{201C}\(row.original)\u{201D} → \u{201C}\(row.suggestion)\u{201D}").font(.subheadline)
                    if !row.explanation.isEmpty {
                        Text(row.explanation).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            ForEach(presentation.upgrades) { row in
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(Strings.Coaching.insteadOfTry(row.original, row.upgrade)).font(.subheadline)
                    if !row.example.isEmpty {
                        Text(row.example).font(.footnote).italic().foregroundStyle(Color.sbSecondaryText)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let improved = presentation.improvedAnswer {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(Strings.Coaching.yourAnswerPolished).font(.headline).foregroundStyle(Color.sbPrimary)
                    Text(improved).textSelection(.enabled)
                }
            }
            Text(presentation.sourceText).font(.caption).foregroundStyle(Color.sbSecondaryText)
        }
        .sbCard()
    }
}
#endif
