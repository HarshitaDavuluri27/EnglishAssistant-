#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// Write, get feedback with corrections beside your own words, save what to learn,
/// then rewrite from memory and compare.
struct WritingPracticeView: View {
    @State private var model: WritingPracticeViewModel

    init(viewModel: WritingPracticeViewModel) {
        _model = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                taskCard
                if let error = model.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(Color.sbPrimary)
                        .sbCard()
                }
                switch model.phase {
                case .writing, .checking:
                    editor(text: $model.text)
                case .feedback:
                    if let feedback = model.feedback {
                        WritingFeedbackSection(feedback: feedback, model: model)
                        rewriteCard(feedback.rewrite)
                    }
                case .rewriting, .checkingRewrite:
                    if let rewrite = model.feedback?.rewrite {
                        rewriteInstructions(rewrite)
                    }
                    editor(text: $model.rewriteText)
                case .rewriteFeedback:
                    if let comparison = model.comparison {
                        comparisonCard(comparison)
                    }
                    if let feedback = model.rewriteFeedback {
                        WritingFeedbackSection(feedback: feedback, model: model)
                    }
                }
            }
            .padding(Spacing.m)
            .frame(maxWidth: Layout.readableContentWidth)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .sbScreenBackground()
        .navigationTitle(model.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if model.isChecking {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Strings.WritingPractice.cancel) { model.cancel() }
                }
            } else if model.phase == .rewriting {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Strings.WritingPractice.backToFeedback) { model.cancelRewrite() }
                }
            }
        }
        .task { await model.load() }
        .onDisappear { model.cancel() }
    }

    private var taskCard: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(model.taskDetail).font(.footnote.weight(.semibold)).foregroundStyle(Color.sbSecondaryText)
            Text(model.task.prompt).font(.body).foregroundStyle(Color.sbPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(model.focusText).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if model.phase == .writing {
                Text(model.feedbackNote).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .sbCard()
    }

    private func editor(text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            TextEditor(text: text)
                .font(.body)
                .frame(minHeight: 260)
                .scrollContentBackground(.hidden)
                .padding(Spacing.xs)
                .background(Color.sbCanvas, in: RoundedRectangle(cornerRadius: Radius.control))
                .overlay { RoundedRectangle(cornerRadius: Radius.control).strokeBorder(Color.sbSeparator) }
                .disabled(model.isChecking)
                .accessibilityLabel(model.isRewriting ? Strings.WritingPractice.yourRewrite : Strings.WritingPractice.yourWriting)
            HStack {
                Label(model.wordCountText, systemImage: model.lengthStatus == .withinRange ? "checkmark.circle" : "text.word.spacing")
                    .font(.footnote)
                    .foregroundStyle(Color.sbSecondaryText)
                Spacer()
            }
            if let status = model.statusText {
                HStack(spacing: Spacing.xs) {
                    ProgressView()
                    Text(status).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
                }
            }
            Button(model.submitTitle) { model.submit() }
                .buttonStyle(.sbPrimary)
                .disabled(!model.canSubmit)
        }
        .sbCard()
    }

    private func rewriteCard(_ rewrite: RewriteTask) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(Strings.WritingPractice.nowRewriteIt, subtitle: rewrite.instruction)
            ForEach(rewrite.checklist, id: \.self) { item in
                Label(item, systemImage: "circle").font(.subheadline).foregroundStyle(Color.sbPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(Strings.WritingPractice.startMyRewrite) { model.startRewrite() }
                .buttonStyle(.sbPrimary)
        }
        .sbCard()
    }

    private func rewriteInstructions(_ rewrite: RewriteTask) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(Strings.WritingPractice.yourRewrite, subtitle: rewrite.instruction)
            ForEach(rewrite.checklist, id: \.self) { item in
                Label(item, systemImage: "circle").font(.subheadline).foregroundStyle(Color.sbPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Toggle(Strings.WritingPractice.showHints, isOn: $model.showsHints)
                .tint(Color.sbAccent)
            ForEach(model.hints) { hint in
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text("\(hint.number). \(hint.original)").font(.subheadline).foregroundStyle(Color.sbSecondaryText).strikethrough()
                    Text(hint.suggestion).font(.subheadline.weight(.semibold)).foregroundStyle(Color.sbPrimary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Strings.WritingPractice.insteadOf(hint.original, hint.suggestion))
            }
        }
        .sbCard()
    }

    private func comparisonCard(_ comparison: RewriteComparisonViewModel) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(Strings.WritingPractice.comparedWithYourFirstVersion, subtitle: comparison.summary)
            ForEach(comparison.rows) { row in
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(row.original).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
                        Text(row.suggestion).font(.subheadline.weight(.semibold)).foregroundStyle(Color.sbPrimary)
                    }
                    Spacer()
                    StatusBadge(row.outcomeTitle, symbol: row.isResolved ? "checkmark.circle" : "arrow.triangle.2.circlepath",
                                tone: row.isResolved ? .growth : .improve)
                }
                .accessibilityElement(children: .combine)
            }
            Text(comparison.wordCountText).font(.footnote).foregroundStyle(Color.sbSecondaryText)
        }
        .sbCard()
    }
}

/// Feedback for one attempt: scores, the text with corrections marked, the
/// corrections beside the original with a save button, upgrades and next steps.
struct WritingFeedbackSection: View {
    let feedback: WritingFeedbackViewModel
    let model: WritingPracticeViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                SectionHeader(feedback.overallTitle, subtitle: feedback.wordCountText)
                ForEach(feedback.criteria) { row in
                    HStack {
                        Text(row.title).font(.subheadline).foregroundStyle(Color.sbPrimary)
                        Spacer()
                        StatusBadge(row.levelTitle, symbol: row.level == nil ? "minus.circle" : (row.isPositive ? "checkmark.circle" : "arrow.up.circle"),
                                    tone: row.level == nil ? .neutral : (row.isPositive ? .growth : .improve))
                    }
                    .accessibilityElement(children: .combine)
                }
                Text(feedback.sourceNote).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .sbCard()

            VStack(alignment: .leading, spacing: Spacing.s) {
                SectionHeader(Strings.WritingPractice.yourWriting, subtitle: feedback.corrections.isEmpty ? nil : Strings.WritingPractice.numberedWordsHaveACorrection)
                Text(markedText)
                    .font(.body)
                    .foregroundStyle(Color.sbPrimary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .sbCard()

            VStack(alignment: .leading, spacing: Spacing.s) {
                HStack {
                    SectionHeader(Strings.WritingPractice.corrections)
                    if !feedback.corrections.isEmpty || !feedback.upgrades.isEmpty {
                        Button(Strings.WritingPractice.saveAll) { Task { await model.saveAll() } }
                            .font(.subheadline.weight(.semibold))
                    }
                }
                if let note = feedback.noCorrectionsText {
                    Text(note).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
                }
                ForEach(feedback.corrections) { row in
                    CorrectionCard(row: row, isSaved: model.isSaved(row.id)) {
                        Task { await model.saveCorrection(id: row.id) }
                    }
                }
            }
            .sbCard()

            if !feedback.upgrades.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.s) {
                    SectionHeader(Strings.WritingPractice.richerVocabulary, subtitle: Strings.WritingPractice.wordsToStretchTowardsC1)
                    ForEach(feedback.upgrades) { row in
                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            Text("\(row.original) → \(row.upgrade)").font(.subheadline.weight(.semibold)).foregroundStyle(Color.sbPrimary)
                            if !row.example.isEmpty {
                                Text(row.example).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                            }
                            SaveButton(isSaved: model.isSaved(row.id)) { Task { await model.saveUpgrade(id: row.id) } }
                        }
                    }
                }
                .sbCard()
            }

            if !feedback.strengths.isEmpty || !feedback.nextSteps.isEmpty || feedback.modelParagraph != nil {
                VStack(alignment: .leading, spacing: Spacing.s) {
                    ForEach(feedback.strengths, id: \.self) { item in
                        Label(item, systemImage: "hand.thumbsup").font(.subheadline).foregroundStyle(Color.sbPrimary)
                    }
                    ForEach(feedback.nextSteps, id: \.self) { item in
                        Label(item, systemImage: "arrow.up.right").font(.subheadline).foregroundStyle(Color.sbPrimary)
                    }
                    if let paragraph = feedback.modelParagraph {
                        Text(Strings.WritingPractice.oneParagraphAtTheNext).font(.subheadline.weight(.semibold)).foregroundStyle(Color.sbPrimary)
                        Text(paragraph).font(.subheadline).foregroundStyle(Color.sbSecondaryText).italic()
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .sbCard()
            }
        }
    }

    /// The learner's own words, unchanged, with corrected spans underlined and numbered.
    private var markedText: AttributedString {
        var result = AttributedString()
        for segment in feedback.segments {
            var part = AttributedString(segment.text)
            if let number = segment.number {
                part.underlineStyle = .single
                part.backgroundColor = Color.sbImprove.opacity(0.25)
                var marker = AttributedString(" \(number)")
                marker.font = .caption2.weight(.bold)
                marker.foregroundColor = Color.sbSecondaryText
                part.append(marker)
            }
            result.append(part)
        }
        return result
    }
}

struct CorrectionCard: View {
    let row: WritingFeedbackViewModel.CorrectionRow
    let isSaved: Bool
    let onSave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text("\(row.number). \(row.kindTitle)\(row.isMistake ? "" : " (optional)")")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.sbSecondaryText)
            Label(row.original, systemImage: "arrow.uturn.backward")
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
                .accessibilityLabel(Strings.WritingPractice.youWrote(row.original))
            Label(row.suggestion, systemImage: "checkmark.circle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.sbPrimary)
                .accessibilityLabel(Strings.WritingPractice.tryText(row.suggestion))
            if !row.explanation.isEmpty {
                Text(row.explanation).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            SaveButton(isSaved: isSaved, action: onSave)
        }
        .padding(.vertical, Spacing.xxs)
    }
}

struct SaveButton: View {
    let isSaved: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(isSaved ? Strings.WritingPractice.savedToMyEnglish : Strings.WritingPractice.saveToMyEnglish, systemImage: isSaved ? "bookmark.fill" : "bookmark")
                .font(.footnote.weight(.semibold))
        }
        .disabled(isSaved)
        .frame(minHeight: Layout.minimumTapTarget)
    }
}

#Preview {
    let factory = ViewModelFactory(dependencies: .preview())
    NavigationStack {
        WritingPracticeView(viewModel: factory.makeWritingPractice(task: WritingTaskCatalogue.all[1], level: .b1))
    }
}
#endif
