#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// One lesson: open it at the source, mark it done, then answer follow-up questions.
struct LessonDetailView: View {
    @State private var viewModel: LessonDetailViewModel
    @Environment(\.openURL) private var openURL

    init(viewModel: LessonDetailViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                header
                doneCard
                questionsSection
                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(Color.sbPrimary)
                }
            }
            .padding(Spacing.m)
            .sbReadableWidth()
        }
        .sbScreenBackground()
        .navigationTitle(viewModel.lesson.title)
        .task { await viewModel.load() }
        #if os(iOS)
        .sheet(isPresented: $viewModel.isBrowserPresented) {
            InAppBrowser(url: viewModel.lesson.url) { viewModel.isBrowserPresented = false }
                .ignoresSafeArea()
        }
        #endif
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Label(viewModel.lesson.skill.title, systemImage: viewModel.lesson.skill.symbolName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.sbAccent)
            Text(viewModel.headerDetail).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
            Text(viewModel.focusText).font(.body).foregroundStyle(Color.sbPrimary)
            Button {
                #if os(iOS)
                viewModel.isBrowserPresented = true
                #else
                openURL(viewModel.lesson.url)
                #endif
            } label: {
                Label(viewModel.openTitle, systemImage: "safari")
            }
            .buttonStyle(.sbPrimary)
            Text(viewModel.attribution).font(.footnote).foregroundStyle(Color.sbSecondaryText)
        }
        .sbCard()
    }

    private var doneCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(Strings.LessonDetail.finished, subtitle: viewModel.ratingQuestion)
            if let done = viewModel.doneText {
                StatusBadge(done, symbol: "checkmark.circle", tone: .growth)
            }
            ViewThatFits {
                HStack(spacing: Spacing.xs) { ratingButtons }
                VStack(alignment: .leading, spacing: Spacing.xs) { ratingButtons }
            }
            Button(Strings.LessonDetail.markDoneWithoutRating) {
                Task { await viewModel.markDone(rating: nil) }
            }
            .frame(minHeight: Layout.minimumTapTarget)
        }
        .sbCard()
    }

    @ViewBuilder private var ratingButtons: some View {
        ForEach(viewModel.ratings, id: \.self) { rating in
            Button {
                Task { await viewModel.markDone(rating: rating) }
            } label: {
                Text(rating.title).frame(minHeight: Layout.minimumTapTarget)
            }
            .buttonStyle(.bordered)
        }
    }

    private var questionsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(Strings.LessonDetail.nowUseIt, subtitle: viewModel.questionsLabel)
            if let notice = viewModel.modelNotice {
                Label(notice, systemImage: "sparkles").font(.footnote).foregroundStyle(Color.sbSecondaryText)
            }
            if viewModel.isLoadingQuestions && viewModel.questions.isEmpty {
                ProgressView(Strings.LessonDetail.writingQuestionsForYou)
            }
            ForEach(viewModel.questions) { question in
                if let answer = viewModel.answers[question.id] {
                    FollowUpQuestionCard(question: question, answer: answer,
                                         scenario: viewModel.scenario(for: question))
                }
            }
            Button {
                Task { await viewModel.loadQuestions() }
            } label: {
                Label(Strings.LessonDetail.differentQuestions, systemImage: "arrow.triangle.2.circlepath")
                    .frame(minHeight: Layout.minimumTapTarget)
            }
            .disabled(viewModel.isLoadingQuestions)
        }
    }
}

private struct FollowUpQuestionCard: View {
    let question: FollowUpQuestion
    let answer: AnswerViewModel
    let scenario: Scenario
    @State private var isTyping = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Label(question.mode == .spoken ? Strings.LessonDetail.sayIt : Strings.LessonDetail.writeIt,
                  systemImage: question.mode == .spoken ? "mic" : "pencil.line")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.sbAccent)
            Text(question.prompt).font(.body).foregroundStyle(Color.sbPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if question.mode == .spoken {
                NavigationLink(value: scenario) {
                    Label(Strings.LessonDetail.answerAloud, systemImage: "mic.fill")
                }
                .buttonStyle(.sbPrimary)
                Button(isTyping ? Strings.LessonDetail.hideTypedAnswer : Strings.LessonDetail.typeMyAnswerInstead) { isTyping.toggle() }
                    .frame(minHeight: Layout.minimumTapTarget)
            }
            if question.mode == .written || isTyping {
                AnswerEditor(answer: answer)
            }
        }
        .sbCard()
    }
}

/// A text box, a "Check my English" button and the feedback.
struct AnswerEditor: View {
    @Bindable var answer: AnswerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            TextEditor(text: $answer.text)
                .frame(minHeight: 120)
                .padding(Spacing.xxs)
                .overlay { RoundedRectangle(cornerRadius: Radius.control).strokeBorder(Color.sbSeparator, lineWidth: 1) }
                .accessibilityLabel(Strings.LessonDetail.yourAnswer)
            HStack {
                Text(answer.wordCountText).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                Spacer()
                if answer.isChecking { ProgressView() }
            }
            Button {
                Task { await answer.check() }
            } label: {
                Label(Strings.LessonDetail.checkMyEnglish, systemImage: "checkmark.bubble")
            }
            .buttonStyle(.sbPrimary)
            .disabled(!answer.canCheck)
            if let error = answer.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(Color.sbPrimary)
            }
            if let feedback = answer.feedback {
                AnswerFeedbackView(feedback: feedback)
            }
        }
    }
}

struct AnswerFeedbackView: View {
    let feedback: AnswerFeedbackViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            StatusBadge(feedback.rubricTitle, symbol: feedback.isPositive ? "star.fill" : "arrow.up.right",
                        tone: feedback.isPositive ? .growth : .improve)
            if !feedback.comment.isEmpty {
                Text(feedback.comment).font(.subheadline).foregroundStyle(Color.sbPrimary)
            }
            ForEach(feedback.checks, id: \.self) { check in
                Label(check, systemImage: "checklist").font(.footnote).foregroundStyle(Color.sbSecondaryText)
            }
            if let none = feedback.noCorrectionsText {
                Label(none, systemImage: "checkmark.seal").font(.subheadline).foregroundStyle(Color.sbPrimary)
            }
            ForEach(feedback.corrections) { correction in
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(correction.kindTitle).font(.footnote.weight(.semibold)).foregroundStyle(Color.sbSecondaryText)
                    Text(correction.original).strikethrough().foregroundStyle(Color.sbSecondaryText)
                        .accessibilityLabel(Strings.LessonDetail.youWrote(correction.original))
                    Text(correction.suggestion).fontWeight(.semibold).foregroundStyle(Color.sbPrimary)
                        .accessibilityLabel(Strings.LessonDetail.better(correction.suggestion))
                    if !correction.explanation.isEmpty {
                        Text(correction.explanation).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                    }
                }
                .padding(.vertical, Spacing.xxs)
            }
            if !feedback.upgrades.isEmpty {
                Text(Strings.LessonDetail.richerWordsToTry).font(.subheadline.weight(.semibold)).foregroundStyle(Color.sbPrimary)
                ForEach(feedback.upgrades) { upgrade in
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text("\(upgrade.original) → \(upgrade.upgrade)").foregroundStyle(Color.sbPrimary)
                        if !upgrade.example.isEmpty {
                            Text(upgrade.example).font(.footnote).italic().foregroundStyle(Color.sbSecondaryText)
                        }
                    }
                }
            }
            if let improved = feedback.improvedAnswer {
                Text(Strings.LessonDetail.yourAnswerPolished).font(.subheadline.weight(.semibold)).foregroundStyle(Color.sbPrimary)
                Text(improved).font(.body).foregroundStyle(Color.sbPrimary).textSelection(.enabled)
            }
            Text(feedback.sourceText).font(.caption).foregroundStyle(Color.sbSecondaryText)
        }
        .padding(Spacing.s)
        .background(Color.sbCanvas, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
    }
}

#Preview {
    let factory = ViewModelFactory(dependencies: .preview())
    NavigationStack { LessonDetailView(viewModel: factory.makeLessonDetail(LessonCatalogue.all[0])) }
        .environment(\.viewModelFactory, factory)
}
#endif
