import Foundation
import Domain

/// `FileStorage` backed by `FileManager`. The only place the app touches it.
public struct FileManagerStorage: FileStorage {
    public init() {}

    public func applicationSupportDirectory() throws -> URL {
        try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
    }

    public var temporaryDirectory: URL { FileManager.default.temporaryDirectory }

    public func createProtectedDirectory(at url: URL) throws {
        var attributes: [FileAttributeKey: Any] = [:]
        #if os(iOS)
        // Readable only while the phone is unlocked, except files already open,
        // so a recording in progress survives the screen locking.
        attributes[.protectionKey] = FileProtectionType.completeUnlessOpen
        #endif
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: attributes)
    }

    public func removeItem(at url: URL) throws {
        try FileManager.default.removeItem(at: url)
    }
}
