#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// Improve and repeat: hear a better version in a British voice, say it again,
/// and compare the two attempts. All wording and state come from the view model.
struct ShadowingView: View {
    @State private var model: ShadowingViewModel

    init(viewModel: ShadowingViewModel) {
        _model = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                AdaptiveStack {
                    betterVersionCard
                    if !model.corrections.isEmpty {
                        phrasesCard
                    }
                }
                AdaptiveStack {
                    retryCard
                    if let comparison = model.comparison {
                        AttemptComparisonView(
                            viewModel: comparison,
                            onPlayFirst: { Task { await model.playFirstAttempt() } },
                            onPlayRetry: { Task { await model.playRetry() } },
                            onRecordAgain: { model.recordAgain() }
                        )
                    }
                }
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(model.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { await model.onAppear() }
        .task(id: model.retryReportID) { await model.processRetry() }
        .onDisappear { Task { await model.onDisappear() } }
    }

    // MARK: Better version

    private var betterVersionCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(Strings.Shadowing.youSaid)
            Text(model.originalText)
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)

            Divider()

            SectionHeader(Strings.Shadowing.aMoreNaturalWayTo)
            if model.isPreparing {
                ProgressView(Strings.Shadowing.findingABetterWording)
            } else if let improved = model.improvedText {
                Text(improved)
                    .font(.title3)
                    .foregroundStyle(Color.sbPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                if let note = model.unchangedNote {
                    StatusBadge(note, symbol: "checkmark.seal", tone: .growth)
                }
                listenButtons
                if let note = model.sourceNote {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(Color.sbSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let note = model.voiceNote {
                    Label(note, systemImage: "speaker.badge.exclamationmark")
                        .font(.footnote)
                        .foregroundStyle(Color.sbSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .sbCard()
    }

    private var listenButtons: some View {
        HStack(spacing: Spacing.s) {
            if model.isSpeaking {
                Button {
                    Task { await model.stopListening() }
                } label: {
                    Label("Stop", systemImage: "stop.fill")
                        .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
                }
                .buttonStyle(.bordered)
            } else {
                Button {
                    Task { await model.listen(rate: .natural) }
                } label: {
                    Label("Listen", systemImage: "speaker.wave.2.fill")
                        .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
                }
                .buttonStyle(.sbPrimary)
                .accessibilityHint(Strings.Shadowing.readsTheBetterVersionIn)
                Button {
                    Task { await model.listen(rate: .slow) }
                } label: {
                    Label("Slowly", systemImage: "tortoise.fill")
                        .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
                }
                .buttonStyle(.bordered)
                .accessibilityHint(Strings.Shadowing.readsTheBetterVersionSlowly)
            }
        }
    }

    // MARK: Phrases

    private var phrasesCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            SectionHeader(Strings.Shadowing.phrasesToKeep, subtitle: Strings.Shadowing.saveThemToMyEnglish)
            ForEach(model.corrections) { row in
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(row.kindTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.sbSecondaryText)
                    Label(row.original, systemImage: "arrow.uturn.backward")
                        .font(.subheadline)
                        .foregroundStyle(Color.sbSecondaryText)
                        .accessibilityLabel(Strings.Shadowing.insteadOf(row.original))
                    Label(row.suggestion, systemImage: "checkmark.circle")
                        .font(.headline)
                        .foregroundStyle(Color.sbPrimary)
                        .accessibilityLabel(Strings.Shadowing.tryText(row.suggestion))
                    Text(row.explanation)
                        .font(.footnote)
                        .foregroundStyle(Color.sbSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    if row.isSaved {
                        StatusBadge(Strings.Shadowing.savedToMyEnglish, symbol: "bookmark.fill", tone: .growth)
                    } else {
                        Button {
                            Task { await model.save(correctionID: row.id) }
                        } label: {
                            Label(Strings.Shadowing.saveToMyEnglish, systemImage: "bookmark")
                                .frame(minHeight: Layout.minimumTapTarget)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                Divider()
            }
            if model.showsSaveAll {
                Button {
                    Task { await model.saveAll() }
                } label: {
                    Label(Strings.Shadowing.saveAll, systemImage: "bookmark.fill")
                        .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
                }
                .buttonStyle(.sbPrimary)
            }
            if let error = model.saveError {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(Color.sbSecondaryText)
            }
        }
        .sbCard()
    }

    // MARK: Retry

    private var retryCard: some View {
        VStack(spacing: Spacing.m) {
            SectionHeader(Strings.Shadowing.yourTurn, subtitle: model.shadowingTip)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let improved = model.improvedText {
                Text(improved)
                    .font(.body)
                    .foregroundStyle(Color.sbPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(model.retry.statusText)
                .font(.headline)
                .foregroundStyle(Color.sbPrimary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.updatesFrequently)
            if model.retry.isRecording {
                Text(model.retry.elapsedText)
                    .font(.title3.monospacedDigit())
                    .foregroundStyle(Color.sbSecondaryText)
                    .accessibilityLabel(Strings.Shadowing.recordingTime(model.retry.elapsedText))
            }
            if model.retryReportID == nil {
                RecordButton(
                    isRecording: model.retry.isRecording,
                    isBusy: model.retry.isRecordButtonBusy,
                    level: model.retry.inputLevel,
                    onPress: { model.retryPressBegan() },
                    onRelease: { model.retryPressEnded() },
                    onToggle: { Task { await model.retryToggle() } }
                )
                .disabled(model.improvedText == nil)
            }
            if model.retry.showsActivityIndicator {
                ProgressView().accessibilityLabel(Strings.Shadowing.working)
            }
            if model.retry.showsRetry {
                Button(Strings.Shadowing.tryAgain) { model.recordAgain() }
                    .buttonStyle(.sbPrimary)
            }
        }
        .padding(.vertical, Spacing.s)
        .sbCard()
    }
}

/// The first attempt and the retry side by side, with measured changes.
struct AttemptComparisonView: View {
    let viewModel: AttemptComparisonViewModel
    let onPlayFirst: () -> Void
    let onPlayRetry: () -> Void
    let onRecordAgain: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(Strings.Shadowing.beforeAndAfter, subtitle: viewModel.summary)

            HStack(alignment: .top, spacing: Spacing.s) {
                attempt(title: Strings.Shadowing.firstTry, text: viewModel.firstText, playTitle: Strings.Shadowing.playFirstTry, onPlay: onPlayFirst)
                attempt(title: Strings.Shadowing.retry, text: viewModel.retryText ?? viewModel.retryTranscriptionMessage ?? "",
                        playTitle: Strings.Shadowing.playRetry, onPlay: onPlayRetry)
            }

            Divider()

            Grid(alignment: .leading, horizontalSpacing: Spacing.s, verticalSpacing: Spacing.xs) {
                GridRow {
                    Text("").gridColumnAlignment(.leading)
                    Text(Strings.Shadowing.first).font(.caption.weight(.semibold)).foregroundStyle(Color.sbSecondaryText)
                    Text(Strings.Shadowing.retry).font(.caption.weight(.semibold)).foregroundStyle(Color.sbSecondaryText)
                    Text("")
                }
                ForEach(viewModel.rows) { row in
                    GridRow {
                        Text(row.title).foregroundStyle(Color.sbSecondaryText)
                        Text(row.before).monospacedDigit().foregroundStyle(Color.sbPrimary)
                        Text(row.after).monospacedDigit().foregroundStyle(Color.sbPrimary)
                        Image(systemName: row.changeSymbol)
                            .foregroundStyle(row.isImprovement ? Color.sbGrowth : Color.sbSecondaryText)
                            .accessibilityLabel(row.changeTitle)
                    }
                    .font(.subheadline)
                    .accessibilityElement(children: .combine)
                }
            }

            if let missed = viewModel.missedWordsText {
                Label(missed, systemImage: "ear")
                    .font(.footnote)
                    .foregroundStyle(Color.sbSecondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button(action: onRecordAgain) {
                Label(Strings.Shadowing.recordAgain, systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
            }
            .buttonStyle(.sbPrimary)
        }
        .sbCard()
    }

    private func attempt(title: String, text: String, playTitle: String, onPlay: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.sbSecondaryText)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Color.sbPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onPlay) {
                Label(playTitle, systemImage: "play.fill")
                    .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

/// A sample first attempt for previews.
enum PreviewReports {
    static let scenario = ScenarioCatalogue.starter
    static let weekend = SessionReport(
        scenarioID: scenario.id, startedAt: AppContext.previewDate,
        audio: RecordedAudio(fileName: "preview.m4a", duration: 14),
        transcript: Transcript(text: Strings.Shadowing.yesIWentToSeaside,
                               localeIdentifier: AppConstants.britishEnglishIdentifier, engine: .fake),
        transcriptionIssue: nil,
        metrics: SpeechMetrics(duration: 14, wordCount: 16, wordsPerMinute: 69, transcribedFillerCount: 0))
}

#Preview {
    NavigationStack {
        ShadowingView(viewModel: ViewModelFactory(dependencies: .preview()).makeShadowing(
            original: PreviewReports.weekend, scenario: PreviewReports.scenario))
    }
}
#endif
