import Foundation
import Domain

/// Where recordings live: a private folder in Application Support, protected by
/// iOS Data Protection. Audio files are never altered after recording.
public struct AudioFileStore: Sendable {
    public let directory: URL
    private let files: any FileStorage

    public init(directory: URL, files: any FileStorage = FileManagerStorage()) {
        self.directory = directory
        self.files = files
    }

    /// The Recordings folder in Application Support.
    public static func makeDefault(files: any FileStorage = FileManagerStorage()) throws -> AudioFileStore {
        let directory = try files.applicationSupportDirectory().appending(path: "Recordings", directoryHint: .isDirectory)
        try files.createProtectedDirectory(at: directory)
        return AudioFileStore(directory: directory, files: files)
    }

    /// The Recordings folder, or the temporary folder if Application Support can't be
    /// used, so recording still works (the files just won't outlive the app).
    public static func makeWithFallback(files: any FileStorage = FileManagerStorage()) -> AudioFileStore {
        (try? makeDefault(files: files)) ?? AudioFileStore(directory: files.temporaryDirectory, files: files)
    }

    public func url(for fileName: String) -> URL {
        directory.appending(path: fileName, directoryHint: .notDirectory)
    }

    public func newFileName() -> String {
        "\(UUID().uuidString).m4a"
    }

    public func delete(fileName: String) {
        try? files.removeItem(at: url(for: fileName))
    }
}
