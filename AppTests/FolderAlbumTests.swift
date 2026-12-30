import Foundation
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
        try await cloud.practice(song)

        try writeSong("Song", album: "Live", track: "3")
        try await cloud.sync()

        #expect(cloud.songs.map(\.id) == [song])
        #expect(cloud.albums == ["Live": ["Song"]])
        #expect(try await cloud.isPracticed(song))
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
        try await cloud.practice(song)

        try writeSong("Song", album: "Live", track: "1")
        try await cloud.sync()

        #expect(cloud.songs.map(\.id) == [song])
        #expect(cloud.albums == ["Live": ["Song"]])
        #expect(try await cloud.isPracticed(song))
    }

    @Test("[SR-7e4e84/AK-w6wp] makes a new song if two imported ones in the album have its name")
    func leavesNamesakesAlone() async throws {
        for album: String in ["One", "Two"] {
            try await cloud.importSong("Song", from: album)
        }
        let imported: [LibrarySong.ID] = cloud.songs.map(\.id)
        let last: LibrarySong.ID = try #require(imported.last)
        try cloud.shelf.change { library in library.move(last, toAlbumNamed: "One") }

        try cloud.writeSong("One/Song")
        try cloud.writeScore("One/Song.mid", bars: Self.bars * 2, keys: [])
        try await cloud.sync()

        #expect(cloud.songs.count == 3)
        for song: LibrarySong.ID in imported {
            #expect(try await cloud.shelf.open(song).song.practiceBars.count == Self.bars)
        }
    }

    @Test("[SR-7e4e84/AK-q47c] makes a new song if two imported ones without an album have its name")
    func leavesSingleNamesakesAlone() async throws {
        for album: String in ["One", "Two"] {
            try await cloud.importSong("Song", from: album)
        }
        let imported: [LibrarySong.ID] = cloud.songs.map(\.id)
        try cloud.shelf.change { library in
            for song: LibrarySong.ID in imported {
                library.move(song, toAlbumNamed: nil)
            }
        }
        #expect(cloud.shelf.library.singles.map(\.id) == imported)

        try cloud.writeSong("Song")
        try cloud.writeScore("Song.mid", bars: Self.bars * 2, keys: [])
        try await cloud.sync()

        #expect(cloud.songs.count == 3)
        for song: LibrarySong.ID in imported {
            #expect(try await cloud.shelf.open(song).song.practiceBars.count == Self.bars)
        }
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

    @Test("[SR-24dfa5/AK-vffr] hands the picture of an album on to the one that gets all its files")
    func passesPicture() async throws {
        try cloud.writeSong("Live/First")
        try cloud.writeSong("Live/Second")
        try cloud.writeSong("Studio/Neighbor")
        try await cloud.sync()
        let live: Album = try #require(cloud.shelf.library.albums.first { album in album.name == "Live" })
        let bytes: Data = .init(PictureFile.bytes(shade: 0))
        let picture: UUID = try #require(try cloud.shelf.setPicture(bytes, of: .album(live.id)))

        for name: String in ["First.mid", "First.wav", "Second.mid", "Second.wav"] {
            try cloud.move("Live/\(name)", to: "Studio/\(name)")
        }
        try await cloud.sync()

        #expect(cloud.albums == ["Studio": ["Neighbor", "First", "Second"]])
        #expect(cloud.shelf.library.albums.map(\.picture) == [picture])
        #expect(try cloud.shelf.picture(picture) == bytes)
    }

    /// Writes the MIDI file of a song and a recording that names its album.
    private func writeSong(_ name: String, album: String, track: String) throws {
        try cloud.write(MP3File.bytes(title: name, album: album, track: track), to: "\(name).mp3")
        try cloud.writeScore("\(name).mid", bars: Self.bars, keys: [])
    }
}
