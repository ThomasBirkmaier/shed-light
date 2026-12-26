import PracticeCore

/// An album or a playlist, as a page shows it.
struct SongList {
    /// The name.
    let name: String
    /// The songs in their order.
    let songs: [LibrarySong.ID]
    /// The album or the playlist, whose next song follows at the end of each one.
    let list: OpenList
    /// Tells whether the place of a song counts, as on an album, so that its number stands beside it.
    let isNumbered: Bool
    /// The page that changes the list.
    let editor: LibraryPage

    /// What the list is, in one word.
    var kind: String { isNumbered ? "Album" : "Playlist" }

    /// Creates the page of an album.
    init(_ album: Album) {
        name = album.name
        songs = album.songs
        list = .album(album.id)
        isNumbered = true
        editor = .albumEditor(album.id)
    }

    /// Creates the page of a playlist.
    init(_ playlist: Gig) {
        name = playlist.name
        songs = playlist.songs
        list = .playlist(playlist.id)
        isNumbered = false
        editor = .playlistEditor(playlist.id)
    }
}
