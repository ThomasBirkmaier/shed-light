import Foundation
import SongFolder

@testable import ShedLight

/// Stands for iCloud with files that it has taken off the iPhone.
nonisolated struct AwaySource: SongSource {
    /// Learns which files the library asks for.
    let fetched: @MainActor ([FilePlace]) -> Void

    func fetch(_ places: [FilePlace]) async {
        await fetched(places)
    }

    func copy(_: FolderFile, into _: URL) throws -> URL {
        throw FolderError.changed
    }
}
