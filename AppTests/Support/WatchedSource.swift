import Foundation
import SongFolder

@testable import ShedLight

/// Tells about each file that the library copies out of a folder.
nonisolated struct WatchedSource: SongSource {
    /// The folder.
    let source: any SongSource
    /// Learns of each file before the library gets it.
    let copied: @MainActor () -> Void

    func fetch(_ places: [FilePlace]) async {
        await source.fetch(places)
    }

    func copy(_ file: FolderFile, into folder: URL) async throws -> URL {
        await copied()
        return try await source.copy(file, into: folder)
    }
}
