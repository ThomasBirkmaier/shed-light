import PracticeCore

/// The album or the playlist from which the drummer opened a song, so that the next song can follow.
enum OpenList: Hashable, Codable {
    /// An album.
    case album(Album.ID)

    /// A playlist.
    case playlist(Gig.ID)
}
