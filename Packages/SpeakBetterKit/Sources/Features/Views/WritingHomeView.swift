#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// Opens writing practice from any tab. Builds its view model from the factory once.
struct WritingEntryLink: View {
    @Environment(\.viewModelFactory) private var factory

    var body: some View {
        if let factory {
            NavigationLink {
                WritingHomeView(viewModel: factory.makeWritingHome())
            } label: {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HStack {
                        Label(Strings.WritingHome.writingPractice, systemImage: "pencil.line")
                            .font(.headline)
                            .foregroundStyle(Color.sbPrimary)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Color.sbSecondaryText).accessibilityHidden(true)
                    }
                    Text(Strings.WritingHome.emailsMessagesOpinionsAndWorkplace)
                        .font(.subheadline)
                        .foregroundStyle(Color.sbSecondaryText)
                        .multilineTextAlignment(.leading)
                }
                .frame(minHeight: Layout.minimumTapTarget)
                .sbCard()
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

/// Writing tasks at the learner's level and one above, and recent attempts.
struct WritingHomeView: View {
    @State private var model: WritingHomeViewModel
    @Environment(\.viewModelFactory) private var factory
    private let columns = [GridItem(.adaptive(minimum: 280), spacing: Spacing.m, alignment: .top)]

    init(viewModel: WritingHomeViewModel) {
        _model = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(model.levelText).font(.headline).foregroundStyle(Color.sbPrimary)
                    Text(model.feedbackNote).font(.subheadline).foregroundStyle(Color.sbSecondaryText)
                    if model.modelAvailability.isAvailable {
                        Button {
                            Task { await model.generateTask() }
                        } label: {
                            Label(model.isGenerating ? Strings.WritingHome.makingATask : Strings.WritingHome.newTaskFromAppleIntelligence, systemImage: "sparkles")
                        }
                        .buttonStyle(.sbPrimary)
                        .disabled(!model.canGenerateTask)
                    }
                    if let generated = model.generatedRow {
                        NavigationLink(value: generated.task) {
                            WritingTaskCard(row: generated)
                        }
                        .buttonStyle(.plain)
                    }
                    if let error = model.errorMessage {
                        Text(error).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                    }
                }
                .sbCard()

                ForEach(model.sections) { section in
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        SectionHeader(section.title, subtitle: section.subtitle)
                        LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.s) {
                            ForEach(section.rows) { row in
                                NavigationLink(value: row.task) {
                                    WritingTaskCard(row: row)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                if !model.history.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        SectionHeader(Strings.WritingHome.yourRecentWriting)
                        ForEach(model.history) { row in
                            HStack(alignment: .firstTextBaseline) {
                                VStack(alignment: .leading, spacing: Spacing.xxs) {
                                    Text(row.isRewrite ? Strings.WritingHome.rewrite(row.title) : row.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Color.sbPrimary)
                                    Text("\(row.date.formatted(date: .abbreviated, time: .shortened)) · \(row.detail)")
                                        .font(.footnote)
                                        .foregroundStyle(Color.sbSecondaryText)
                                }
                                Spacer()
                                if let result = row.resultTitle {
                                    StatusBadge(result, symbol: "chart.bar", tone: .neutral)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .sbCard()
                }
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(model.title)
        .navigationDestination(for: WritingTask.self) { task in
            if let factory {
                WritingPracticeView(viewModel: factory.makeWritingPractice(task: task, level: model.level))
            }
        }
        .task { await model.load() }
    }
}

struct WritingTaskCard: View {
    let row: WritingHomeViewModel.TaskRow

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Text(row.title).font(.headline).foregroundStyle(Color.sbPrimary)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Color.sbSecondaryText).accessibilityHidden(true)
            }
            Text(row.prompt)
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
            HStack(spacing: Spacing.xs) {
                Text(row.detail).font(.footnote).foregroundStyle(Color.sbSecondaryText)
                StatusBadge(row.registerTitle, symbol: "person.2", tone: .neutral)
            }
        }
        .frame(minHeight: Layout.minimumTapTarget)
        .sbCard()
        .contentShape(Rectangle())
    }
}

#Preview {
    let factory = ViewModelFactory(dependencies: .preview())
    NavigationStack { WritingHomeView(viewModel: factory.makeWritingHome()) }
        .environment(\.viewModelFactory, factory)
}
#endif
