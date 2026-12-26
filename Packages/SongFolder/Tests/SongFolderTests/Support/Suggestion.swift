import struct Foundation.UUID

@testable import SongFolder

/// A suggestion as far as the tests look at it.
struct Suggestion: Equatable {
    /// The song, or nothing for a new one.
    let song: UUID?
    /// The paths of the files by what they are for the song.
    let files: [SongPart: String]
}
