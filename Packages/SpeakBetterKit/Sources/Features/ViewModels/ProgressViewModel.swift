import Foundation
import Observation
import Domain

@MainActor
@Observable
public final class ProgressViewModel {
    public struct Row: Equatable, Sendable, Identifiable {
        public var id: UUID
        public var title: String
        public var date: Date
        public var durationText: String
        public var paceText: String?
        public var hasTranscript: Bool
    }

    public private(set) var rows: [Row] = []
    public private(set) var errorMessage: String?
    public var isEmpty: Bool { rows.isEmpty }

    private let sessions: any PracticeSessionRepository
    private let scenarioTitle: @Sendable (String) -> String?

    public init(
        sessions: any PracticeSessionRepository,
        scenarioTitle: @escaping @Sendable (String) -> String? = { ScenarioCatalogue.scenario(id: $0)?.title }
    ) {
        self.sessions = sessions
        self.scenarioTitle = scenarioTitle
    }

    public func load() async {
        do {
            rows = try await sessions.recentSessions(limit: 50).map(makeRow)
            errorMessage = nil
        } catch {
            errorMessage = Strings.Progress.yourSavedPracticeCouldntBe(error.localizedDescription)
        }
    }

    public func delete(at offsets: IndexSet) async {
        let ids = offsets.map { rows[$0].id }
        for id in ids { await delete(id: id) }
    }

    public func delete(id: UUID) async {
        do {
            try await sessions.deleteSession(id: id)
            rows.removeAll { $0.id == id }
        } catch {
            errorMessage = Strings.Progress.thatAttemptCouldntBeDeleted(error.localizedDescription)
        }
    }

    private func makeRow(_ session: PracticeSession) -> Row {
        Row(
            id: session.id,
            title: scenarioTitle(session.scenarioID) ?? Strings.Progress.practice,
            date: session.startedAt,
            durationText: Formatters.duration(session.metrics.duration),
            paceText: session.metrics.wordsPerMinute.map { Strings.Progress.wpm(Int($0)) },
            hasTranscript: session.transcript != nil
        )
    }
}
