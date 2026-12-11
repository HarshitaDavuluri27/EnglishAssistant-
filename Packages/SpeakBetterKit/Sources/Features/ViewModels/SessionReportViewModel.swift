import Foundation
import Domain

/// Ready-to-display values for a session report. Numbers that couldn't be
/// measured honestly read "Not measured".
public struct SessionReportViewModel: Equatable, Sendable {
    public struct Row: Equatable, Sendable, Identifiable {
        public var title: String
        public var value: String
        public var id: String { title }
    }

    public struct Warning: Equatable, Sendable, Identifiable {
        public var message: String
        public var symbolName: String
        public var id: String { message }
    }

    public static let notMeasured = "Not measured"

    public let transcriptText: String?
    public let transcriptionMessage: String?
    public let rows: [Row]
    public let warnings: [Warning]
    public let saveError: String?

    public init(report: SessionReport, saveError: String? = nil) {
        transcriptText = report.transcript?.text
        transcriptionMessage = report.transcript == nil ? report.transcriptionIssue?.message : nil
        let m = report.metrics
        rows = [
            Row(title: "Length", value: Formatters.duration(m.duration)),
            Row(title: "Words", value: m.wordCount.map(String.init) ?? Self.notMeasured),
            Row(title: "Pace", value: m.wordsPerMinute.map { "\(Int($0)) words a minute" } ?? Self.notMeasured),
            Row(title: "Fillers heard", value: m.transcribedFillerCount.map(String.init) ?? Self.notMeasured),
            Row(title: "Long pauses", value: m.longPauseCount.map(String.init) ?? Self.notMeasured),
        ]
        warnings = m.flags
            .sorted { $0.rawValue < $1.rawValue }
            .map { Warning(message: $0.message, symbolName: $0.symbolName) }
        self.saveError = saveError
    }
}
