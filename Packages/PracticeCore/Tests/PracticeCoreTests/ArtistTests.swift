import Testing

@testable import PracticeCore

/// Checks which artist the songs and albums have.
@Suite
struct ArtistTests {
    /// A library with three songs in an album and a single; no one has an artist.
    private static let unnamed: Library = {
        let summary = SongSummary(of: Sketch.threeSections.song)
        var library = Library.empty
        let first = library.album(named: "First")
        for name in ["One", "Two", "Three"] {
            _ = library.importSong(fileName: name, summary: summary, into: first)
        }
        _ = library.importSong(fileName: "Single", summary: summary, into: nil)
        return library
    }()

    /// The album of this library.
    private static let album: Album.ID = unnamed.albums[0].id

    /// The songs of this library: three in the album and the single.
    private static let songs: [LibrarySong.ID] = unnamed.songs.map(\.id)

    /// Returns the library after a change.
    private static func changed(_ library: Library = unnamed, by change: (inout Library) -> Void) -> Library {
        var result = library
        change(&result)
        return result
    }

    /// Returns the artists of all songs of a library.
    private static func artists(of library: Library) -> [String?] {
        songs.map { song in library.artist(ofSong: song) }
    }

    @Test("[SR-17fbee/AK-t649] lists the albums and the other songs of an artist")
    func lists() {
        let library = Self.changed { library in
            library.setArtist("Ash", ofAlbum: Self.album)
            library.setArtist("Birch", ofSong: Self.songs[1])
            library.setArtist("Birch", ofSong: Self.songs[3])
        }

        #expect(library.artists == ["Ash", "Birch"])
        #expect(library.albums(of: "Ash").map(\.id) == [Self.album])
        #expect(library.songs(of: "Ash").isEmpty)
        #expect(library.albums(of: "Birch").isEmpty)
        #expect(library.songs(of: "Birch").map(\.id) == [Self.songs[1], Self.songs[3]])
    }

    @Test("[SR-17fbee/AK-dnjt] gives an album the artist that its songs share")
    func shared() {
        let library = Self.changed { library in
            library.setArtist("Ash", ofSong: Self.songs[0])
            library.setArtist("ash", ofSong: Self.songs[1])
            library.setArtist("Ash", ofSong: Self.songs[2])
        }

        #expect(library.artist(ofAlbum: Self.album) == "Ash")
        #expect(library.artists == ["Ash"])
        #expect(library.albums(of: "Ash").map(\.id) == [Self.album])
        #expect(library.songs(of: "Ash").isEmpty)
    }

    @Test("[SR-17fbee/AK-dnjt] gives an album no artist if its songs differ", arguments: ["Birch", nil])
    func mixed(name: String?) {
        let library = Self.changed { library in
            library.setArtist("Ash", ofSong: Self.songs[0])
            library.setArtist("Ash", ofSong: Self.songs[1])
            library.setArtist(name, ofSong: Self.songs[2])
        }

        #expect(library.artist(ofAlbum: Self.album) == nil)
        #expect(library.albums(of: "Ash").isEmpty)
        #expect(library.songs(of: "Ash").map(\.id) == [Self.songs[0], Self.songs[1]])
        #expect(library.artist(ofSong: Self.songs[2]) == name)
    }

    @Test("[SR-17fbee/AK-sndg] takes names that differ in case or spaces for the same artist")
    func names() {
        let library = Self.changed { library in
            library.setArtist(" The Ash\n", ofSong: Self.songs[3])
            library.setArtist("the ash", ofAlbum: Self.album)
        }

        #expect(Self.artists(of: library) == ["the ash", "the ash", "the ash", "The Ash"])
        #expect(library.artists == ["the ash"])
        #expect(library.albums(of: "THE ASH").map(\.id) == [Self.album])
        #expect(library.songs(of: "THE ASH").map(\.id) == [Self.songs[3]])
    }

    @Test("[SR-17fbee/AK-sndg] takes a name of spaces alone for none", arguments: ["", " ", nil])
    func noName(name: String?) {
        let library = Self.changed { library in
            library.setArtist("Ash", ofSong: Self.songs[3])
            library.setArtist(name, ofSong: Self.songs[3])
            library.setArtist(name, ofAlbum: Self.album)
        }

        #expect(library == Self.unnamed)
        #expect(library.artists.isEmpty)
    }

    @Test("[SR-17fbee/AK-hz9n] changes the artist of the songs with that of their album")
    func follow() {
        let library = Self.changed { library in
            library.setArtist("Birch", ofSong: Self.songs[2])
            library.setArtist("Ash", ofAlbum: Self.album)
            library.setArtist("Oak", ofAlbum: Self.album)
        }

        #expect(Self.artists(of: library) == ["Oak", "Oak", "Birch", nil])
    }

    @Test("[SR-17fbee/AK-hz9n] changes the artist that the songs of an album share", arguments: ["Oak", nil])
    func followShared(name: String?) {
        let library = Self.changed { library in
            for song in Self.songs.prefix(3) {
                library.setArtist("Ash", ofSong: song)
            }
            library.setArtist(name, ofAlbum: Self.album)
        }

        #expect(Self.artists(of: library) == [name, name, name, nil])
        #expect(library.artist(ofAlbum: Self.album) == name)
    }

    @Test("[SR-17fbee/AK-czrb] keeps the artist of a song that leaves its album")
    func stays() {
        let named = Self.changed { library in library.setArtist("Ash", ofAlbum: Self.album) }
        let single = Self.changed(named) { library in library.move(Self.songs[0], to: nil, at: 0) }
        let back = Self.changed(single) { library in library.move(Self.songs[0], to: Self.album, at: 0) }
        let moved = Self.changed(named) { library in
            let other = library.album(named: "Second")
            library.setArtist("Birch", ofAlbum: other)
            library.move(Self.songs[0], to: other, at: 0)
            library.move(Self.songs[3], to: other, at: 0)
        }

        #expect(Self.artists(of: single) == ["Ash", "Ash", "Ash", nil])
        #expect(back == named)
        #expect(Self.artists(of: moved) == ["Ash", "Ash", "Ash", "Birch"])
    }

    @Test("[SR-17fbee/AK-czrb] keeps the artist of the songs of a removed album")
    func removedAlbum() {
        let library = Self.changed { library in
            library.setArtist("Ash", ofAlbum: Self.album)
            library.setArtist("Birch", ofSong: Self.songs[1])
            library.remove(album: Self.album)
        }

        #expect(library.albums.isEmpty)
        #expect(Self.artists(of: library) == ["Ash", "Birch", "Ash", nil])
    }

    @Test("[SR-17fbee/AK-zwys] reads back the artists, and a library without them")
    func stored() throws {
        let library = Self.changed { library in
            library.setArtist("Ash", ofAlbum: Self.album)
            library.setArtist("Birch", ofSong: Self.songs[1])
        }

        #expect(try StorageTests.reread(library) == library)
        #expect(try StorageTests.reread(Self.unnamed) == Self.unnamed)
    }
}
