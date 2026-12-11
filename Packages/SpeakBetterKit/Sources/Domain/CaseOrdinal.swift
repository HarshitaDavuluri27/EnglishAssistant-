import Foundation

extension CaseIterable where Self: Equatable, AllCases == [Self] {
    /// The case's position in declaration order, which is the natural order for
    /// levels and skills. Safe: every case is in `allCases`.
    public var ordinal: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

/// A built-in list that should never be empty turned out to be.
public enum CatalogueError: Error, Equatable, Sendable {
    case empty(String)
}
