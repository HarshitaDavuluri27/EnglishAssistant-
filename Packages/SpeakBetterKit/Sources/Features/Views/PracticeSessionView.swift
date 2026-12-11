#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem
#if canImport(UIKit)
import UIKit
#endif

/// One speaking turn: the prompt, the push-to-talk button and the report.
struct PracticeSessionView: View {
    @State private var model: PracticeSessionViewModel
    @Environment(\.openURL) private var openURL
    @Environment(\.viewModelFactory) private var factory
    @State private var shadowing: ShadowingViewModel?

    init(viewModel: PracticeSessionViewModel) {
        _model = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                if let banner = model.speechBanner {
                    speechBanner(banner)
                }
                AdaptiveStack {
                    promptCard
                    if let report = model.report {
                        VStack(alignment: .leading, spacing: Spacing.m) {
                            SessionReportView(
                                viewModel: report,
                                onPlay: { Task { await model.playRecording() } },
                                onTryAgain: { model.reset() },
                                onImprove: improveAction
                            )
                            SessionCoachingView(viewModel: model.coaching)
                        }
                    } else {
                        recorderCard
                    }
                }
            }
            .padding(Spacing.m)
            .sbScreenWidth()
        }
        .sbScreenBackground()
        .navigationTitle(model.scenario.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if model.showsCancel {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { Task { await model.cancel() } }
                }
            }
        }
        .navigationDestination(isPresented: Binding(
            get: { shadowing != nil },
            set: { if !$0 { shadowing = nil } }
        )) {
            if let shadowing { ShadowingView(viewModel: shadowing) }
        }
        .task { await model.onAppear() }
        .onDisappear { Task { await model.onDisappear() } }
    }

    private var promptCard: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Label(model.scenario.category.title, systemImage: model.scenario.category.symbolName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.sbSecondaryText)
            Text(model.scenario.prompt)
                .font(.title2)
                .foregroundStyle(Color.sbPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if let setting = model.scenario.setting {
                Label(setting, systemImage: "mappin.and.ellipse")
                    .font(.subheadline)
                    .foregroundStyle(Color.sbSecondaryText)
            }
            if let note = model.scenario.culturalNote {
                Label(note, systemImage: "cup.and.saucer")
                    .font(.footnote)
                    .foregroundStyle(Color.sbSecondaryText)
            }
            if let focus = model.coaching.retryFocus {
                Label("This time: \(focus)", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.sbPrimary)
            }
            Label(model.scenario.tip, systemImage: "lightbulb")
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
            Text(model.suggestedLengthText)
                .font(.footnote)
                .foregroundStyle(Color.sbSecondaryText)
        }
        .sbCard()
    }

    private var recorderCard: some View {
        VStack(spacing: Spacing.m) {
            Text(model.statusText)
                .font(.headline)
                .foregroundStyle(Color.sbPrimary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.updatesFrequently)

            if model.isRecording {
                Text(model.elapsedText)
                    .font(.title3.monospacedDigit())
                    .foregroundStyle(Color.sbSecondaryText)
                    .accessibilityLabel("Recording time \(model.elapsedText)")
            }

            RecordButton(
                isRecording: model.isRecording,
                isBusy: model.isRecordButtonBusy,
                level: model.inputLevel,
                onPress: { model.pressBegan() },
                onRelease: { model.pressEnded() },
                onToggle: { Task { await model.toggleRecording() } }
            )

            if model.showsActivityIndicator {
                ProgressView().accessibilityLabel("Working")
            }
            if model.showsPermissionHelp {
                VStack(spacing: Spacing.s) {
                    Text("SpeakBetter needs the microphone to hear your answers. Recordings stay on this iPhone.")
                        .font(.subheadline)
                        .foregroundStyle(Color.sbSecondaryText)
                        .multilineTextAlignment(.center)
                    Button("Open Settings") { openSettings() }
                        .buttonStyle(.sbPrimary)
                }
            }
            if model.showsRetry {
                Button("Try again") { model.reset() }
                    .buttonStyle(.sbPrimary)
            }
        }
        .padding(.vertical, Spacing.s)
        .sbCard()
    }

    private func speechBanner(_ banner: SpeechBanner) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Label(banner.message, systemImage: "waveform.badge.exclamationmark")
                .font(.subheadline)
                .foregroundStyle(Color.sbPrimary)
            if let title = banner.actionTitle, let action = banner.action {
                Button {
                    switch action {
                    case .openSettings: openSettings()
                    case .prepare: Task { await model.prepareSpeech() }
                    }
                } label: {
                    if model.isPreparingSpeech {
                        ProgressView()
                    } else {
                        Text(title)
                    }
                }
                .buttonStyle(.sbPrimary)
                .disabled(model.isPreparingSpeech)
            }
        }
        .sbCard()
    }

    private var improveAction: (() -> Void)? {
        guard model.canImproveAndRepeat else { return nil }
        return { openShadowing() }
    }

    private func openShadowing() {
        guard let report = model.shadowingReport else { return }
        shadowing = factory?.makeShadowing(original: report, scenario: model.scenario,
                                            feedback: model.coaching.conversationFeedback)
    }

    private func openSettings() {
        #if canImport(UIKit)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            openURL(url)
        }
        #endif
    }
}

#Preview {
    NavigationStack {
        PracticeSessionView(viewModel: ViewModelFactory(dependencies: .preview()).makePracticeSession(for: ScenarioCatalogue.all[0]))
    }
}
#endif
