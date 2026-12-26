import PracticeCore

/// A screen that the list of the songs leads to.
enum LibraryPage: Hashable {
    /// The name and the order of an album.
    case album(Album.ID)

    /// The drum map of a song, or the one for all songs.
    case drumMap(LibrarySong.ID?)

    /// The notices of the libraries that the app contains.
    case licenses

    /// The songs of a performance.
    case playlist(Gig.ID)

    /// The settings that hold for every song.
    case settings

    /// The title, the album and the playlists of a song.
    case song(LibrarySong.ID)

    /// The measurement of how late the sound arrives.
    case sync
}
