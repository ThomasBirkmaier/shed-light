import Observation
import PracticeCore

/// The covers of all songs, which the app draws from their notes away from the main thread.
@Observable
final class CoverRack {
    /// The covers that are ready.
    private(set) var covers: [LibrarySong.ID: SongCover] = [:]
    /// The cover of the song that comes with the app.
    @ObservationIgnored let demo: SongCover = .init(
        Song(file: DemoSong.score, placement: .unmeasured, audioDuration: nil, edits: .unchanged)
    )

    /// Tells whether each song has a cover.
    func isComplete(for library: Library) -> Bool {
        library.songs.allSatisfy { song in covers[song.id] != nil }
    }

    /// Draws the covers of new songs, and again those of songs whose notes may have changed.
    func update(from shelf: SongShelf) async {
        for song: LibrarySong in shelf.library.songs {
            guard !Task.isCancelled else {
                return
            }
            // A song that the app cannot read keeps an empty cover, and tells the reason when the drummer opens it.
            if let cover: SongCover = try? await shelf.cover(of: song.id), covers[song.id] != cover {
                covers[song.id] = cover
            }
        }
    }

    /// What the cover of a song shows; without a song it is the one that comes with the app.
    func art(of song: LibrarySong.ID?, in library: Library) -> CoverArt {
        CoverArt(
            cover: song.map { song in covers[song] } ?? demo,
            look: CoverLook(
                ofAlbumAt: library.albums.firstIndex { album in song.map(album.songs.contains) ?? false }
            )
        )
    }

    /// What the cover of an album or a playlist shows: its songs, one after the other.
    func art(of songs: [LibrarySong.ID], in library: Library) -> CoverArt {
        CoverArt(
            cover: SongCover(joining: songs.compactMap { song in covers[song] }),
            look: songs.first.map { song in art(of: song, in: library).look } ?? .pale
        )
    }
}
