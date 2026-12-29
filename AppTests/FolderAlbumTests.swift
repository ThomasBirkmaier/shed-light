import PracticeCore
import Testing

@testable import ShedLight

/// Checks which albums the songs from the folder in iCloud Drive come into.
@Suite("Albums of the songs from the folder")
struct FolderAlbumTests {
    /// The number of bars of each song.
    private static let bars: Int = 8
    /// The name of the first album.
    ///
    /// The app tells two versions of the same second apart by their size, so no other name may be as long.
    private static let demo: String = "Demo tape"

    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    @Test("[SR-0cb152/AK-wcwb] takes the album of a song at the top from its recording")
    func readsAlbum() async throws {
        try writeSong("Second", album: "Live", track: "2")
        try await cloud.sync()
        try writeSong("First", album: "Live", track: "1")
        try cloud.writeSong("Single")
        try await cloud.sync()

        #expect(cloud.albums == ["Live": ["First", "Second"]])
        #expect(cloud.shelf.library.singles.map(\.title) == ["Single"])
    }

    @Test("[SR-0cb152/AK-yh94] moves a song at the top when its recording names another album")
    func followsAlbum() async throws {
        try writeSong("Song", album: Self.demo, track: "1")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try await addSection(to: song)

        try writeSong("Song", album: "Live", track: "3")
        try await cloud.sync()

        #expect(cloud.songs.map(\.id) == [song])
        #expect(cloud.albums == ["Live": ["Song"]])
        #expect(try cloud.shelf.record(of: song).edits.addedMarkers.count == 1)
    }

    @Test("[SR-0cb152/AK-cv6g] leaves a song at the top in the album that the drummer chose")
    func keepsChosenAlbum() async throws {
        try writeSong("Song", album: Self.demo, track: "1")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.shelf.change { library in library.move(song, toAlbumNamed: "Mine") }

        try writeSong("Song", album: "Live", track: "1")
        try await cloud.sync()

        #expect(cloud.albums == ["Mine": ["Song"]])
    }

    @Test("[SR-7e4e84/AK-cz9g] gives new files at the top to the imported song in their album")
    func findsImportedSong() async throws {
        try await cloud.importSong("Song", from: "Live")
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try await addSection(to: song)

        try writeSong("Song", album: "Live", track: "1")
        try await cloud.sync()

        #expect(cloud.songs.map(\.id) == [song])
        #expect(cloud.albums == ["Live": ["Song"]])
        #expect(try cloud.shelf.record(of: song).edits.addedMarkers.count == 1)
    }

    @Test("[SR-24dfa5/AK-qdxv] follows the files of a song from the top into a folder and back")
    func followsMovedFiles() async throws {
        try writeSong("Song", album: "Live", track: "1")
        try await cloud.sync()
        try cloud.writeSong("Other/Neighbor")
        for name: String in ["Song.mid", "Song.mp3"] {
            try cloud.move(name, to: "Other/\(name)")
        }
        try await cloud.sync()
        #expect(cloud.albums == ["Other": ["Song", "Neighbor"]])

        for name: String in ["Song.mid", "Song.mp3"] {
            try cloud.move("Other/\(name)", to: name)
        }
        try await cloud.sync()

        #expect(cloud.albums == ["Live": ["Song"], "Other": ["Neighbor"]])
    }

    @Test("[SR-24dfa5/AK-w5h1] follows a song of which one file moves and the other one is exported anew")
    func followsFileAndExport() async throws {
        try cloud.writeSong("Live/Song")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try cloud.writeSong("Studio/Neighbor")
        try cloud.move("Live/Song.mid", to: "Studio/Song.mid")
        try await cloud.sync()
        #expect(cloud.albums == ["Live": ["Song"], "Studio": ["Neighbor"]])

        try cloud.export(WAVFile.bytes(clicks: [1], duration: 16), to: "Studio/Song.wav")
        try await cloud.sync()

        #expect(cloud.albums == ["Studio": ["Neighbor", "Song"]])
        #expect(cloud.shelf.library.song(song)?.title == "Song")
        #expect(cloud.keeper.waiting.count == 1)
    }

    @Test("[SR-24dfa5/AK-a7rt] keeps the artist of an album whose folder gets another name")
    func keepsArtist() async throws {
        try cloud.writeSong("Live/Guest")
        try cloud.writeSong("Live/Song")
        try await cloud.sync()
        let guest: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Guest" }?.id)
        let album: Album.ID = try #require(cloud.shelf.library.albums.first?.id)
        try cloud.shelf.change { library in
            library.setArtist("The Oaks", ofAlbum: album)
            library.setArtist("Ash", ofSong: guest)
        }

        try cloud.move("Live", to: "Live 2026")
        try await cloud.sync()

        #expect(cloud.albums == ["Live 2026": ["Guest", "Song"]])
        #expect(cloud.shelf.library.albums.map(\.artist) == ["The Oaks"])
    }

    /// Writes the MIDI file of a song and a recording that names its album.
    private func writeSong(_ name: String, album: String, track: String) throws {
        try cloud.write(MP3File.bytes(title: name, album: album, track: track), to: "\(name).mp3")
        try cloud.writeScore("\(name).mid", bars: Self.bars, keys: [])
    }

    /// Adds a section to a song.
    private func addSection(to song: LibrarySong.ID) async throws {
        let opened: SongShelf.OpenedSong = try await cloud.shelf.open(song)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(.addSectionStart(opened.song.practiceBars[1].range.lowerBound, name: "Break"))
        try cloud.shelf.save(session, of: song)
    }
}
