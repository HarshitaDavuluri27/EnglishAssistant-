#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// C1 to C2 challenges: a fresh task, answered aloud or in writing, with a language check.
struct ChallengeView: View {
    @State private var viewModel: ChallengeViewModel

    init(viewModel: ChallengeViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                SectionHeader(viewModel.title, subtitle: viewModel.summary)
                if let notice = viewModel.modelNotice {
                    Label(notice, systemImage: "sparkles").font(.footnote).foregroundStyle(Color.sbSecondaryText)
                }

                Picker("Kind", selection: $viewModel.selectedKind) {
                    Text("Any").tag(ChallengeKind?.none)
                    ForEach(viewModel.kinds) { kind in
                        Text(kind.title).tag(ChallengeKind?.some(kind))
                    }
                }
                .pickerStyle(.menu)
                .onChange(of: viewModel.selectedKind) {
                    Task { await viewModel.generate() }
                }

                if viewModel.isGenerating && viewModel.challenge == nil {
                    ProgressView("Making a challenge for you…")
                }

                if let challenge = viewModel.challenge {
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        Text(challenge.title).font(.title3.weight(.semibold)).foregroundStyle(Color.sbPrimary)
                        if let level = viewModel.levelText {
                            StatusBadge(level, symbol: "mountain.2", tone: .neutral)
                        }
                        Text(challenge.prompt).font(.body).foregroundStyle(Color.sbPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Label(challenge.tip, systemImage: "lightbulb").font(.subheadline).foregroundStyle(Color.sbSecondaryText)
                        if !challenge.focusKeywords.isEmpty {
                            Text("Phrases that could help: " + challenge.focusKeywords.joined(separator: ", "))
                                .font(.footnote).foregroundStyle(Color.sbSecondaryText)
                        }
                        if let source = viewModel.sourceText {
                            Text(source).font(.caption).foregroundStyle(Color.sbSecondaryText)
                        }
                        NavigationLink(value: challenge) {
                            Label("Answer aloud", systemImage: "mic.fill")
                        }
                        .buttonStyle(.sbPrimary)
                    }
                    .sbCard()

                    if let answer = viewModel.answer {
                        VStack(alignment: .leading, spacing: Spacing.s) {
                            SectionHeader("Or write your answer", subtitle: "You'll get grammar corrections and a polished version.")
                            AnswerEditor(answer: answer)
                        }
                        .sbCard()
                        .id(answer.id)
                    }
                }

                Button {
                    Task { await viewModel.generate() }
                } label: {
                    Label("New challenge", systemImage: "arrow.triangle.2.circlepath")
                        .frame(minHeight: Layout.minimumTapTarget)
                }
                .disabled(viewModel.isGenerating)

                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(Color.sbPrimary)
                }

                VStack(alignment: .leading, spacing: Spacing.s) {
                    SectionHeader("Classic challenges", subtitle: "Always here, to answer aloud as often as you like.")
                    ForEach(viewModel.classics) { scenario in
                        NavigationLink(value: scenario) { ScenarioCard(scenario: scenario) }
                            .buttonStyle(.plain)
                    }
                }
            }
            .padding(Spacing.m)
            .sbReadableWidth()
        }
        .sbScreenBackground()
        .navigationTitle("Road to C2")
        .task { await viewModel.load() }
    }
}

#Preview {
    let factory = ViewModelFactory(dependencies: .preview())
    NavigationStack { ChallengeView(viewModel: factory.makeChallenge(kind: .idioms)).scenarioDestination() }
        .environment(\.viewModelFactory, factory)
}
#endif
