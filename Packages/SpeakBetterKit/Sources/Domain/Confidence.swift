import Foundation

// Confidence practice: hear a better version in a British voice, shadow it,
// record again, and compare the two attempts side by side.

public enum SpeakingRate: String, Codable, CaseIterable, Sendable {
    case slow, natural

    public var title: String {
        switch self {
        case .slow: "Slowly"
        case .natural: "Natural speed"
        }
    }
}

public protocol SpeechSynthesisService: Sendable {
    /// Speaks the text in a voice for the locale. Returns when finished or stopped.
    func speak(_ text: String, locale: Locale, rate: SpeakingRate) async
    func stop() async
    /// True when a voice for this locale is installed.
    func hasVoice(for locale: Locale) async -> Bool
}

/// One row of a before-and-after comparison.
public struct ComparisonRow: Equatable, Sendable, Identifiable {
    public enum Change: Equatable, Sendable { case better, same, worse, unknown }
    public var title: String
    public var before: String
    public var after: String
    public var change: Change
    public var id: String { title }
}

/// Compares a first attempt with a retry, using only measured numbers.
public enum AttemptComparison {
    public static func rows(first: SessionReport, firstFeedback: ConversationFeedback?,
                            retry: SessionReport, retryFeedback: ConversationFeedback?) -> [ComparisonRow] {
        func text(_ value: Int?) -> String { value.map(String.init) ?? "–" }
        func change(_ a: Int?, _ b: Int?, higherIsBetter: Bool) -> ComparisonRow.Change {
            guard let a, let b else { return .unknown }
            if a == b { return .same }
            return (b > a) == higherIsBetter ? .better : .worse
        }
        var rows: [ComparisonRow] = []
        let w1 = first.metrics.wordCount, w2 = retry.metrics.wordCount
        rows.append(ComparisonRow(title: "Words", before: text(w1), after: text(w2), change: change(w1, w2, higherIsBetter: true)))
        let f1 = first.metrics.transcribedFillerCount, f2 = retry.metrics.transcribedFillerCount
        rows.append(ComparisonRow(title: "Fillers heard", before: text(f1), after: text(f2), change: change(f1, f2, higherIsBetter: false)))
        let p1 = first.metrics.longPauseCount, p2 = retry.metrics.longPauseCount
        rows.append(ComparisonRow(title: "Long pauses", before: text(p1), after: text(p2), change: change(p1, p2, higherIsBetter: false)))
        if firstFeedback != nil || retryFeedback != nil {
            let q1 = firstFeedback?.questionsAsked.count, q2 = retryFeedback?.questionsAsked.count
            rows.append(ComparisonRow(title: "Questions back", before: text(q1), after: text(q2), change: change(q1, q2, higherIsBetter: true)))
            let d1 = firstFeedback?.detailCount, d2 = retryFeedback?.detailCount
            rows.append(ComparisonRow(title: "Specific details", before: text(d1), after: text(d2), change: change(d1, d2, higherIsBetter: true)))
            let r1 = firstFeedback?.rubric, r2 = retryFeedback?.rubric
            rows.append(ComparisonRow(title: "Overall", before: r1?.title ?? "–", after: r2?.title ?? "–",
                                      change: change(r1?.rawValue, r2?.rawValue, higherIsBetter: true)))
        }
        return rows
    }
}

// MARK: - Reminders

/// The learner's reminder choices. Local notifications only: nothing leaves the iPhone.
public struct ReminderSettings: Codable, Equatable, Sendable {
    public var isEnabled: Bool
    public var hour: Int
    public var minute: Int
    /// A gentle extra nudge the day after a missed day.
    public var nudgeAfterMissedDay: Bool

    public init(isEnabled: Bool = false, hour: Int = 19, minute: Int = 0, nudgeAfterMissedDay: Bool = true) {
        self.isEnabled = isEnabled
        self.hour = min(max(hour, 0), 23)
        self.minute = min(max(minute, 0), 59)
        self.nudgeAfterMissedDay = nudgeAfterMissedDay
    }
}

public struct PlannedReminder: Equatable, Sendable, Identifiable {
    public enum Kind: String, Equatable, Sendable { case daily, missedDay }
    public var id: String
    public var date: Date
    public var kind: Kind
    public var title: String
    public var body: String
}

public protocol ReminderScheduler: Sendable {
    /// Asks for permission to show notifications. Returns true when allowed.
    func requestPermission() async -> Bool
    /// Replaces every reminder SpeakBetter has scheduled with these.
    func replaceReminders(with reminders: [PlannedReminder]) async throws
}

/// Works out the next week of reminders. Re-run whenever the learner practises,
/// so a day with practice gets no reminder and a missed day gets a friendly nudge.
public struct ReminderPlanner: Sendable {
    public var daysAhead: Int

    public init(daysAhead: Int = 7) {
        self.daysAhead = daysAhead
    }

    public func plan(settings: ReminderSettings, lastPractice: Date?, now: Date, dailyMinutes: Int,
                     calendar: Calendar = .current) -> [PlannedReminder] {
        guard settings.isEnabled else { return [] }
        let practisedToday = lastPractice.map { calendar.isDate($0, inSameDayAs: now) } ?? false
        var reminders: [PlannedReminder] = []
        for offset in 0..<daysAhead {
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)),
                  let time = calendar.date(bySettingHour: settings.hour, minute: settings.minute, second: 0, of: day),
                  time > now
            else { continue }
            if offset == 0 && practisedToday { continue }
            // Days since the last practice, as of this reminder.
            let gap = lastPractice.flatMap {
                calendar.dateComponents([.day], from: calendar.startOfDay(for: $0), to: day).day
            }
            if settings.nudgeAfterMissedDay, let gap, gap == 2 {
                reminders.append(PlannedReminder(
                    id: "missed.\(Int(day.timeIntervalSince1970))", date: time, kind: .missedDay,
                    title: "We missed you yesterday",
                    body: "No worries. A quick \(min(dailyMinutes, 5))-minute chat today keeps your streak of progress going."))
            } else {
                reminders.append(PlannedReminder(
                    id: "daily.\(Int(day.timeIntervalSince1970))", date: time, kind: .daily,
                    title: "Time to practise",
                    body: "Your \(dailyMinutes) minutes of English are ready when you are."))
            }
        }
        return reminders
    }
}
