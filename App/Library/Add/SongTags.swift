/// What a recording says about itself, as music programs and stores write it into the file.
nonisolated struct SongTags: Equatable, Sendable {
    /// The title of the song, or nothing if the file does not name it.
    var title: String?
    /// The artist of the album, or else that of the song, or nothing if the file names neither.
    var artist: String?
    /// The name of the album, or nothing if the file does not name it.
    var album: String?
    /// The place of the song in the album, or nothing if the file does not name it.
    var track: Int?
}
