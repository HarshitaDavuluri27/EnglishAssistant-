import Foundation

/// The few file operations SpeakBetter needs, and nothing more. The app uses
/// `FileManagerStorage` from Infrastructure; tests use an in-memory fake.
public protocol FileStorage: Sendable {
    /// The app's private Application Support folder, created if needed.
    func applicationSupportDirectory() throws -> URL
    /// Somewhere to keep files when Application Support can't be reached.
    var temporaryDirectory: URL { get }
    /// Creates a folder (and any parents) whose files are readable only while the
    /// phone is unlocked, except files that are already open.
    func createProtectedDirectory(at url: URL) throws
    func removeItem(at url: URL) throws
}
