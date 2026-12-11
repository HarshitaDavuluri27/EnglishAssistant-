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

    public static let notMeasured = Strings.Report.notMeasured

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
            Row(title: Strings.Report.length, value: Formatters.duration(m.duration)),
            Row(title: Strings.Report.words, value: m.wordCount.map(String.init) ?? Self.notMeasured),
            Row(title: Strings.Report.pace, value: m.wordsPerMinute.map { Strings.Report.wordsAMinute(Int($0)) } ?? Self.notMeasured),
            Row(title: Strings.Report.fillersHeard, value: m.transcribedFillerCount.map(String.init) ?? Self.notMeasured),
            Row(title: Strings.Report.longPauses, value: m.longPauseCount.map(String.init) ?? Self.notMeasured),
        ]
        warnings = m.flags
            .sorted { $0.rawValue < $1.rawValue }
            .map { Warning(message: $0.message, symbolName: $0.symbolName) }
        self.saveError = saveError
    }
}
