import PracticeCore
import Testing

@testable import ShedLight

/// Checks what the pages of the library show.
@Suite("Library pages")
struct LibraryTests {
    /// The library of the test.
    private var library: Library = .empty
    /// The songs in the order in which they came in.
    private let songs: [LibrarySong.ID]

    /// Takes three songs into the library.
    init() {
        let summary: SongSummary = .init(
            of: PracticeCore.Song(
                file: DemoSong.score,
                placement: .unmeasured,
                audioDuration: nil,
                edits: .unchanged
            )
        )
        var filled: Library = .empty
        songs = ["Storm 10", "Ember", "Storm 9"].map { name in
            filled.importSong(fileName: name, summary: summary, into: nil)
        }
        library = filled
    }

    @Test("[SR-2066a1/AK-c6vz] lists all songs by their titles, also those of albums")
    mutating func sortsSongs() {
        library.move(songs[0], to: library.album(named: "Album"), at: .max)

        #expect(library.songsByTitle.map(\.title) == ["Ember", "Storm 9", "Storm 10"])
    }

    @Test("[SR-2066a1/AK-n6v7] shows the albums and the playlists in the order in which they came in")
    mutating func keepsOrderOfLists() {
        for (album, playlist): (String, String) in [("Storm", "Tour"), ("Ember", "Club")] {
            _ = library.album(named: album)
            _ = library.addGig(named: playlist)
        }

        #expect(library.albums.map(\.name) == ["Storm", "Ember"])
        #expect(library.gigs.map(\.name) == ["Tour", "Club"])
    }

    @Test("[SR-19d9ff/AK-d112] [SR-19d9ff/AK-t3rv] tells the album of a song, and nothing if it has none")
    mutating func tellsAlbum() {
        library.move(songs[0], to: library.album(named: "Storm"), at: .max)
        library.setArtist("The Oaks", ofSong: songs[1])

        #expect(library.origin(of: songs[0], besides: nil) == "Storm")
        #expect(library.origin(of: songs[1], besides: nil) == nil)
    }

    @Test("[SR-2066a1/AK-r2jh] tells how many songs a list has and how long they are")
    func measuresLists() throws {
        let length: Double = try #require(library.song(songs[0])).summary.duration

        #expect(library.duration(of: songs) == length * 3)
        #expect(library.extent(of: songs) == "3 songs, \(Int((length * 3 / 60).rounded())) minutes")
        #expect(library.extent(of: []) == "0 songs, 0 minutes")
    }

    @Test("[SR-2066a1/AK-x5bn] leaves the pages of what the drummer deletes, and only those")
    mutating func leavesPages() {
        let album: Album.ID = library.album(named: "Album")
        let playlist: Gig.ID = library.addGig(named: "Playlist")
        let pages: [LibraryPage] = [
            .album(album), .albumEditor(album), .playlist(playlist), .playlistEditor(playlist),
            .song(songs[0]), .drumMap(songs[0]), .drumMap(nil), .settings
        ]
        #expect(pages.filter { page in page.exists(in: library) } == pages)

        library.remove(album: album)
        library.remove(gig: playlist)
        library.remove(song: songs[0])

        #expect(pages.filter { page in page.exists(in: library) } == [.drumMap(nil), .settings])
    }
}
