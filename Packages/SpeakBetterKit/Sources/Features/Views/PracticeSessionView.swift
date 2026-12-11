#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem
#if canImport(UIKit)
import UIKit
#endif

/// One speaking turn: the prompt, the push-to-talk button and the report.
struct PracticeSessionView: View {
    @State private var model: RecordingModel
    @Environment(AppModel.self) private var appModel
    @Environment(\.openURL) private var openURL

    init(scenario: Scenario, dependencies: AppDependencies, locale: Locale) {
        _model = State(initialValue: RecordingModel(scenario: scenario, dependencies: dependencies, locale: locale))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                if let availability = model.speechAvailability, let message = availability.bannerMessage {
                    speechBanner(availability, message: message)
                }
                AdaptiveStack {
                    promptCard
                    if case .report(let report) = model.phase {
                        SessionReportView(
                            report: report,
                            saveError: model.saveError,
                            onPlay: { Task { await model.playRecording() } },
                            onTryAgain: { model.reset() }
                        )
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
            if model.phase.isActive {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { Task { await model.cancel() } }
                }
            }
        }
        .task { await model.refreshSpeechAvailability() }
        .onDisappear {
            // Also fires on tab switches: stop the microphone, but let an answer
            // that is already being transcribed finish and save.
            Task {
                await model.cancelIfRecording()
                await appModel.refresh()
            }
        }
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
            Label(model.scenario.tip, systemImage: "lightbulb")
                .font(.subheadline)
                .foregroundStyle(Color.sbSecondaryText)
            Text("Aim for about \(model.scenario.suggestedSeconds) seconds.")
                .font(.footnote)
                .foregroundStyle(Color.sbSecondaryText)
        }
        .sbCard()
    }

    private var recorderCard: some View {
        VStack(spacing: Spacing.m) {
            Text(model.phase.statusText)
                .font(.headline)
                .foregroundStyle(Color.sbPrimary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.updatesFrequently)

            if model.phase.isRecording {
                Text(Formatters.duration(model.elapsed))
                    .font(.title3.monospacedDigit())
                    .foregroundStyle(Color.sbSecondaryText)
                    .accessibilityLabel("Recording time \(Formatters.duration(model.elapsed))")
            }

            RecordButton(
                isRecording: model.phase.isRecording,
                isBusy: model.phase.isActive && !model.phase.isRecording,
                level: model.inputLevel,
                onPress: { model.pressBegan() },
                onRelease: { model.pressEnded() },
                onToggle: { Task { await model.toggleRecording() } }
            )

            switch model.phase {
            case .transcribing, .analysing, .stopping, .preparing, .requestingPermission:
                ProgressView().accessibilityLabel("Working")
            case .permissionDenied:
                VStack(spacing: Spacing.s) {
                    Text("SpeakBetter needs the microphone to hear your answers. Recordings stay on this iPhone.")
                        .font(.subheadline)
                        .foregroundStyle(Color.sbSecondaryText)
                        .multilineTextAlignment(.center)
                    Button("Open Settings") { openSettings() }
                        .buttonStyle(.sbPrimary)
                }
            case .failed:
                Button("Try again") { model.reset() }
                    .buttonStyle(.sbPrimary)
            default:
                EmptyView()
            }
        }
        .padding(.vertical, Spacing.s)
        .sbCard()
    }

    private func speechBanner(_ availability: SpeechAvailability, message: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Label(message, systemImage: "waveform.badge.exclamationmark")
                .font(.subheadline)
                .foregroundStyle(Color.sbPrimary)
            if let title = availability.actionTitle {
                Button {
                    if availability == .permissionDenied {
                        openSettings()
                    } else {
                        Task { await model.prepareSpeech() }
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
        PracticeSessionView(scenario: ScenarioCatalogue.all[0], dependencies: .preview(), locale: Locale(identifier: "en-GB"))
    }
    .environment(AppModel(dependencies: .preview()))
}
#endif
