import PracticeCore

/// A screen that the library leads to.
enum LibraryPage: Hashable {
    /// The songs of an album.
    case album(Album.ID)

    /// The name and the order of an album.
    case albumEditor(Album.ID)

    /// The drum map of a song, or the one for all songs.
    case drumMap(LibrarySong.ID?)

    /// The folder in iCloud Drive.
    case folder

    /// The notices of the libraries that the app contains.
    case licenses

    /// The songs of a performance.
    case playlist(Gig.ID)

    /// The name, the order and the choice of the songs of a performance.
    case playlistEditor(Gig.ID)

    /// The settings that hold for every song.
    case settings

    /// The title, the album and the playlists of a song.
    case song(LibrarySong.ID)

    /// The measurement of how late the sound arrives.
    case sync

    /// Tells whether the page lists songs, and does not change anything.
    var isList: Bool {
        switch self {
        case .album, .playlist:
            true

        case .albumEditor, .drumMap, .folder, .licenses, .playlistEditor, .settings, .song, .sync:
            false
        }
    }

    /// Tells whether the library still has what the page shows.
    func exists(in library: Library) -> Bool {
        switch self {
        case .album(let id), .albumEditor(let id):
            library.album(id) != nil

        case .drumMap(let id):
            id.map { id in library.song(id) != nil } ?? true

        case .folder, .licenses, .settings, .sync:
            true

        case .playlist(let id), .playlistEditor(let id):
            library.playlist(id) != nil

        case .song(let id):
            library.song(id) != nil
        }
    }
}
