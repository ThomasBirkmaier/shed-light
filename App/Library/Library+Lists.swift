import Foundation
import PracticeCore

/// What the pages show of the library.
extension Library {
    /// The seconds in a minute.
    private static let minute: Double = 60

    /// All songs in the order of their titles, in which the drummer finds one by its name.
    var songsByTitle: [LibrarySong] {
        songs.sorted { first, second in
            first.title.localizedStandardCompare(second.title) == .orderedAscending
        }
    }

    /// Finds an album, or returns nothing if the drummer deleted it.
    func album(_ id: Album.ID) -> Album? { albums.first { album in album.id == id } }

    /// Finds the album on which a song stands, or returns nothing for a single song.
    func album(of song: LibrarySong.ID) -> Album? { albums.first { album in album.songs.contains(song) } }

    /// Finds a playlist, or returns nothing if the drummer deleted it.
    func playlist(_ id: Gig.ID) -> Gig? { gigs.first { gig in gig.id == id } }

    /// Returns the songs of an album or a playlist in their order; there are none if the drummer deleted it.
    func songs(of list: OpenList) -> [LibrarySong.ID] {
        switch list {
        case .album(let id):
            album(id)?.songs ?? []

        case .playlist(let id):
            playlist(id)?.songs ?? []
        }
    }

    /// Adds the lengths of some songs, in seconds.
    func duration(of songs: [LibrarySong.ID]) -> Double {
        self.songs(songs).map(\.summary.duration).reduce(0, +)
    }

    /// Tells how much a list holds, such as `4 songs, 22 minutes`.
    func extent(of songs: [LibrarySong.ID]) -> String {
        let minutes: Int = .init((duration(of: songs) / Self.minute).rounded())
        return "\(songs.count.counting("song")), \(minutes.counting("minute"))"
    }
}
