#if canImport(SwiftData)
import Foundation
import SwiftData
import Domain

/// My English expressions, stored like results and writing: a kind, a date and JSON.
/// The date is the last time the expression was saved or practised, so the newest
/// work comes first.
extension SwiftDataLearningRepository: ExpressionRepository {
    static let expressionKind = "expression"

    public func expressions() async throws -> [SavedExpression] {
        try items(kind: Self.expressionKind, limit: 5_000)
    }

    public func saveExpression(_ expression: SavedExpression) async throws {
        try upsert(expression, id: expression.id, kind: Self.expressionKind, date: expression.uses.map(\.date).max() ?? Date())
    }

    public func deleteExpression(id: UUID) async throws {
        let kind = Self.expressionKind
        let descriptor = FetchDescriptor<StoredItemRecord>(predicate: #Predicate { $0.id == id && $0.kind == kind })
        for record in try modelContext.fetch(descriptor) {
            modelContext.delete(record)
        }
        try modelContext.save()
    }
}
#endif
