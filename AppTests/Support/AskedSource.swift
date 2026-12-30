import Foundation
import SongFolder

@testable import ShedLight

/// Tells which files the library asks for, and copies those of a folder.
nonisolated struct AskedSource: SongSource {
    /// The folder.
    let source: any SongSource
    /// Learns which files the library asks for.
    let fetched: @MainActor ([FilePlace]) -> Void

    func fetch(_ places: [FilePlace]) async {
        await fetched(places)
    }

    func copy(_ file: FolderFile, into folder: URL) async throws -> URL {
        try await source.copy(file, into: folder)
    }
}
