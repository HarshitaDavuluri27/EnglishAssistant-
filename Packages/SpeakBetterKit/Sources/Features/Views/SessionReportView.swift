#if canImport(SwiftUI)
import SwiftUI
import Domain
import DesignSystem

/// Measurements first, with an honest "not measured" when a number would be a guess.
struct SessionReportView: View {
    let report: SessionReport
    let saveError: String?
    let onPlay: () -> Void
    let onTryAgain: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            SectionHeader("What you said", subtitle: "Exactly as recognised, with no corrections")
            if let transcript = report.transcript {
                Text(transcript.text)
                    .font(.body)
                    .foregroundStyle(Color.sbPrimary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let issue = report.transcriptionIssue {
                Label(issue.message, systemImage: "text.badge.xmark")
                    .font(.subheadline)
                    .foregroundStyle(Color.sbSecondaryText)
            }

            Divider()

            SectionHeader("Measurements")
            metricRow("Length", Formatters.duration(report.metrics.duration))
            metricRow("Words", report.metrics.wordCount.map(String.init) ?? "Not measured")
            metricRow("Pace", report.metrics.wordsPerMinute.map { "\(Int($0)) words a minute" } ?? "Not measured")
            metricRow("Fillers heard", report.metrics.transcribedFillerCount.map(String.init) ?? "Not measured")
            metricRow("Long pauses", report.metrics.longPauseCount.map(String.init) ?? "Not measured")

            if !report.metrics.flags.isEmpty {
                FlowBadges(flags: report.metrics.flags.sorted { $0.rawValue < $1.rawValue })
            }

            if let saveError {
                Label(saveError, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(Color.sbSecondaryText)
            }

            HStack(spacing: Spacing.s) {
                Button(action: onPlay) {
                    Label("Play recording", systemImage: "play.fill")
                        .frame(maxWidth: .infinity, minHeight: Layout.minimumTapTarget)
                }
                .buttonStyle(.bordered)
                Button(action: onTryAgain) {
                    Label("Try again", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.sbPrimary)
            }
        }
        .sbCard()
    }

    private func metricRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(Color.sbSecondaryText)
            Spacer()
            Text(value).foregroundStyle(Color.sbPrimary).monospacedDigit()
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }
}

private struct FlowBadges: View {
    let flags: [QualityFlag]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            ForEach(flags, id: \.self) { flag in
                StatusBadge(flag.message, symbol: flag.symbolName, tone: .improve)
            }
        }
    }
}
#endif
