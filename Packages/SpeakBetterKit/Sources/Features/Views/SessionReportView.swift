#if canImport(SwiftUI)
import SwiftUI
import DesignSystem

/// Displays a `SessionReportViewModel`. All wording and formatting comes from the view model.
struct SessionReportView: View {
    let viewModel: SessionReportViewModel
    let onPlay: () -> Void
    let onTryAgain: () -> Void
    /// Opens "Improve and repeat". Nil when there are no words to improve.
    var onImprove: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader(Strings.Report.whatYouSaid, subtitle: Strings.Report.exactlyAsRecognisedWithNo)
            if let text = viewModel.transcriptText {
                Text(text)
                    .font(.body)
                    .foregroundStyle(Color.sbPrimary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let message = viewModel.transcriptionMessage {
                Label(message, systemImage: "text.badge.xmark")
                    .font(.subheadline)
                    .foregroundStyle(Color.sbSecondaryText)
            }

            Divider()

            SectionHeader(Strings.Report.measurements)
            ForEach(viewModel.rows) { row in
                HStack {
                    Text(row.title).foregroundStyle(Color.sbSecondaryText)
                    Spacer()
                    Text(row.value).foregroundStyle(Color.sbPrimary).monospacedDigit()
                }
                .font(.subheadline)
                .accessibilityElement(children: .combine)
            }

            ForEach(viewModel.warnings) { warning in
                StatusBadge(warning.message, symbol: warning.symbolName, tone: .improve)
            }

            if let saveError = viewModel.saveError {
                Label(saveError, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(Color.sbSecondaryText)
            }

            if let onImprove {
                Button(action: onImprove) {
                    Label(Strings.Report.improveAndRepeat, systemImage: "waveform.and.mic")
                        .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
                }
                .buttonStyle(.sbPrimary)
                .accessibilityHint(Strings.Report.hearAMoreNaturalVersion)
            }

            HStack(spacing: Spacing.s) {
                Button(action: onPlay) {
                    Label(Strings.Report.playRecording, systemImage: "play.fill")
                        .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
                }
                .buttonStyle(.bordered)
                Button(action: onTryAgain) {
                    Label(Strings.Report.tryAgain, systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.sbPrimary)
            }
        }
        .sbCard()
    }
}
#endif
