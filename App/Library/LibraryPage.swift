import PracticeCore
import SongFolder

/// A screen that the library leads to.
enum LibraryPage: Hashable {
    /// The songs of an album.
    case album(Album.ID)

    /// The name and the order of an album.
    case albumEditor(Album.ID)

    /// The albums and the other songs of an artist.
    case artist(String)

    /// The drum map of a song, or the one for all songs.
    case drumMap(LibrarySong.ID?)

    /// The folder in iCloud Drive, or the choice of a song for one of its files.
    case folder(FilePlace?)

    /// The notices of the libraries that the app contains.
    case licenses

    /// The files that wait to come into the library, named by the tray that holds them.
    case newFiles(ObjectIdentifier)

    /// The songs of a performance.
    case playlist(Gig.ID)

    /// The name, the order and the choice of the songs of a performance.
    case playlistEditor(Gig.ID)

    /// The settings that hold for every song.
    case settings

    /// The files of a song, and how its notes lie against the recording.
    case song(LibrarySong.ID)

    /// The title, the album and the playlists of a song.
    case songEditor(LibrarySong.ID)

    /// The measurement of how late the sound arrives.
    case sync

    /// Tells whether the page lists songs, and does not change anything.
    var isList: Bool {
        switch self {
        case .album, .artist, .playlist:
            true

        case .albumEditor, .drumMap, .folder, .licenses, .newFiles, .playlistEditor, .settings, .song,
            .songEditor, .sync:
            false
        }
    }

    /// Tells whether the page shows files that wait to come into the library.
    var isNewFiles: Bool {
        if case .newFiles = self {
            return true
        }
        return false
    }

    /// Tells whether the library still has what the page shows.
    func exists(in library: Library) -> Bool {
        switch self {
        case .album(let id), .albumEditor(let id):
            library.album(id) != nil

        case .artist(let name):
            library.knownArtist(name) != nil

        case .drumMap(let id):
            id.map { id in library.song(id) != nil } ?? true

        case .folder, .licenses, .newFiles, .settings, .sync:
            true

        case .playlist(let id), .playlistEditor(let id):
            library.playlist(id) != nil

        case .song(let id), .songEditor(let id):
            library.song(id) != nil
        }
    }
}
