public import struct Foundation.UUID

/// A song in the library.
public struct LibrarySong: Hashable, Identifiable, Codable, Sendable {
    /// Tells the song from the others; the files and the record of the song carry it.
    public let id: UUID

    /// The common name of the files that the song came from, without their extensions.
    ///
    /// Files with the same name in the same album are a new export of the song.
    public internal(set) var fileName: String

    /// The title that the app shows.
    public internal(set) var title: String

    /// The artist of the song itself, or nothing if the song has the one of its album or none.
    public internal(set) var artist: String?

    /// Names the picture that the drummer gave the song itself, or nothing.
    public internal(set) var picture: UUID?

    /// What the list of songs shows about the song.
    public internal(set) var summary: SongSummary
}
