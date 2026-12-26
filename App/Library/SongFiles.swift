import Foundation

/// The files of one song.
nonisolated struct SongFiles: Hashable, Sendable {
    /// The name by which the song is known until the drummer gives it another one.
    let name: String
    /// The name of the album that the song comes from, or nothing for a single song.
    let album: String?
    /// The file with the drums, the tempo and the sections.
    let midi: URL
    /// The file with the band, or nothing if the song has none.
    let audio: URL?
    /// The file with only the drums, or nothing if the song has none.
    let drums: URL?
    /// The names that the files of a song in the library had when they came in; files from earlier times have none.
    var originalNames: [SongPart: String] = [:]
}
