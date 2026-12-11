import Foundation

/// Where recordings live: a private folder in Application Support, protected by
/// iOS Data Protection. Audio files are never altered after recording.
public struct AudioFileStore: Sendable {
    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public static func makeDefault() throws -> AudioFileStore {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let directory = base.appendingPathComponent("Recordings", isDirectory: true)
        var attributes: [FileAttributeKey: Any] = [:]
        #if os(iOS)
        // Readable only while the phone is unlocked, except files already open,
        // so a recording in progress survives the screen locking.
        attributes[.protectionKey] = FileProtectionType.completeUnlessOpen
        #endif
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: attributes)
        return AudioFileStore(directory: directory)
    }

    public func url(for fileName: String) -> URL {
        directory.appendingPathComponent(fileName, isDirectory: false)
    }

    public func newFileName() -> String {
        "\(UUID().uuidString).m4a"
    }

    public func delete(fileName: String) {
        try? FileManager.default.removeItem(at: url(for: fileName))
    }
}
