import PracticeCore
import Testing

@testable import ShedLight

/// Checks what the pages of the library show of the artists.
@Suite("Artists in the library")
struct ArtistPageTests {
    /// The library of the test: an album with two songs, and two singles.
    private var library: Library = .empty
    /// The songs in the order in which they came in.
    private let songs: [LibrarySong.ID]
    /// The album of the first two.
    private let album: Album.ID

    /// Takes the songs into the library, without an artist.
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
        let harvest: Album.ID = filled.album(named: "Harvest")
        songs = ["One", "Two", "Three", "Four"].enumerated().map { place, name in
            filled.importSong(fileName: name, summary: summary, into: place < 2 ? harvest : nil)
        }
        album = harvest
        library = filled
    }

    @Test("[SR-3bb58b/AK-w8dn] names the artists by their names as soon as there are two")
    mutating func namesArtists() {
        #expect(!library.namesArtists)
        library.setArtist("The Oaks", ofAlbum: album)
        #expect(!library.namesArtists)
        #expect(library.origin(of: songs[0], besides: nil) == "Harvest")
        library.setArtist(nil, ofAlbum: album)
        library.setArtist("The Oaks", ofSong: songs[0])
        #expect(library.guest(of: songs[0]) == nil)

        library.setArtist("ash", ofSong: songs[2])

        #expect(library.namesArtists)
        #expect(library.artistsByName == ["ash", "The Oaks"])
    }

    @Test("[SR-3bb58b/AK-c3vt] shows the albums and the other songs of an artist, and how many there are")
    mutating func showsArtist() {
        library.setArtist("The Oaks", ofAlbum: album)
        library.setArtist("The Oaks", ofSong: songs[2])
        library.setArtist("Ash", ofSong: songs[3])

        #expect(library.allSongs(of: "The Oaks") == Array(songs.prefix(3)))
        #expect(library.extent(ofArtist: "The Oaks") == "1 album, 3 songs")
        #expect(library.extent(ofArtist: "Ash") == "1 song")

        library.setArtist("Ash", ofSong: songs[1])
        #expect(library.allSongs(of: "The Oaks") == [songs[0], songs[2]])
        #expect(library.extent(ofArtist: "Ash") == "2 songs")
        #expect(library.singlesByTitle(of: "ash").map(\.title) == ["Four", "Two"])
    }

    @Test("[SR-3bb58b/AK-t5zc] writes the name of an artist everywhere as the drummer wrote it last")
    mutating func respells() {
        library.setArtist("the oaks", ofAlbum: album)
        library.setArtist("the oaks", ofSong: songs[2])

        library.setArtist("The Oaks", ofSong: songs[3])
        library.respell("The Oaks")

        #expect(library.artists == ["The Oaks"])
        #expect(library.artist(ofAlbum: album) == "The Oaks")
        #expect(library.artist(ofSong: songs[2]) == "The Oaks")
    }

    @Test("[SR-3bb58b/AK-m6kz] tells the artist and the album of a song, and the artist of an album")
    mutating func tellsOrigin() {
        library.setArtist("The Oaks", ofAlbum: album)
        library.setArtist("the oaks", ofSong: songs[2])
        library.setArtist("Ash", ofSong: songs[1])

        #expect(library.origin(of: songs[0], besides: nil) == "The Oaks, Harvest")
        #expect(library.origin(of: songs[1], besides: "Ash") == "Harvest")
        #expect(library.origin(of: songs[2], besides: "The Oaks") == nil)
        #expect(library.origin(of: songs[3], besides: nil) == nil)
        #expect(library.guest(of: songs[0]) == nil)
        #expect(library.guest(of: songs[1]) == "Ash")
        #expect(library.namesArtists)
        #expect(library.knownArtist(library.artist(ofAlbum: album)) == "The Oaks")
    }

    @Test("[SR-3bb58b/AK-r9hp] leaves the page of an artist of whom nothing is left")
    mutating func leavesPage() {
        library.setArtist("Ash", ofSong: songs[2])
        let page: LibraryPage = .artist("Ash")
        #expect(page.exists(in: library))

        library.setArtist("ash", ofSong: songs[2])
        #expect(page.exists(in: library))

        library.setArtist(nil, ofSong: songs[2])
        #expect(!page.exists(in: library))

        library.setArtist("Ash", ofAlbum: album)
        library.remove(song: songs[0])
        library.remove(song: songs[1])
        #expect(page.exists(in: library))
        library.remove(album: album)
        #expect(!page.exists(in: library))
    }
}
