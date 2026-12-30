import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks which picture stands on the covers of songs, albums and playlists.
@Suite("Pictures on the covers")
struct PictureTests {
    /// The folder and the library.
    private let cloud: CloudRehearsal
    /// The covers.
    private let rack: CoverRack = .init()

    /// The only album.
    private var album: Album {
        get throws { try #require(cloud.shelf.library.albums.first) }
    }

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    /// Returns the file of a cover for a gray picture.
    private func cover(_ shade: UInt8) async throws -> Data {
        try #require(await CoverPicture.cut(from: Data(PictureFile.bytes(shade: shade)))).file
    }

    /// Writes the files of a song whose recording has tags, and a gray picture or none.
    private func writeSong(
        _ name: String,
        _ tags: KeyValuePairs<String, String>,
        picture shade: UInt8?
    ) throws {
        try cloud.writeScore("\(name).mid", bars: 2, keys: [])
        try cloud.write(
            shade.map { shade in MP3File.bytes(tags, picture: PictureFile.bytes(shade: shade)) }
                ?? MP3File.bytes(tags),
            to: "\(name).mp3"
        )
    }

    /// Takes two songs without a picture into an album.
    private func addAlbum() async throws {
        try writeSong("One", ["TALB": "Live", "TRCK": "1"], picture: nil)
        try writeSong("Two", ["TALB": "Live", "TRCK": "2"], picture: nil)
        try await cloud.sync()
    }

    /// Returns the files of the pictures on the covers of the songs in the album.
    private func songPictures() async throws -> [Data?] {
        await rack.update(from: cloud.shelf)
        return try album.songs.map { song in rack.art(of: song, in: cloud.shelf.library).picture?.file }
    }

    /// Returns the file of the picture on the cover of the album.
    private func albumPicture() async throws -> Data? {
        await rack.update(from: cloud.shelf)
        return rack.art(of: try album, in: cloud.shelf.library).picture?.file
    }

    @Test("[SR-afbc2e/AK-cm0y] shows the picture of the album, and on a song with its own that one")
    func showsChosenPictures() async throws {
        try await addAlbum()
        #expect(try await albumPicture() == nil)
        let first: Data = try await cover(40)
        let second: Data = try await cover(200)

        try cloud.shelf.setPicture(first, of: .album(try album.id))
        try cloud.shelf.setPicture(second, of: .song(try album.songs[1]))

        #expect(first != second)
        #expect(try await albumPicture() == first)
        #expect(try await songPictures() == [first, second])
        #expect(rack.isComplete(for: cloud.shelf.library))
    }

    @Test("[SR-afbc2e/AK-qzn9] keeps the pictures of the drummer when recordings with other ones come in")
    func keepsChosenPictures() async throws {
        try await addAlbum()
        let first: Data = try await cover(40)
        let second: Data = try await cover(200)
        try cloud.shelf.setPicture(first, of: .album(try album.id))
        try cloud.shelf.setPicture(second, of: .song(try album.songs[1]))

        try writeSong("One", ["TALB": "Live", "TRCK": "1"], picture: 90)
        try writeSong("Two", ["TALB": "Live", "TRCK": "2"], picture: 150)
        try await cloud.sync()

        #expect(try await albumPicture() == first)
        #expect(try await songPictures() == [first, second])
        #expect(rack.recordedPictures.count == 2)
    }

    @Test("[SR-afbc2e/AK-sfb0] shows the cover from before when the drummer takes the picture away")
    func showsFormerCover() async throws {
        try writeSong("One", ["TALB": "Live", "TRCK": "1"], picture: 90)
        try await cloud.sync()
        let recorded: Data? = try await albumPicture()
        try cloud.shelf.setPicture(try await cover(40), of: .album(try album.id))
        #expect(try await albumPicture() != recorded)

        try cloud.shelf.setPicture(nil, of: .album(try album.id))

        #expect(recorded != nil)
        #expect(try await albumPicture() == recorded)
    }

    @Test("[SR-afbc2e/AK-pq85] keeps no picture that nothing uses any more")
    func deletesOldPictures() async throws {
        try await addAlbum()
        let song: LibrarySong.ID = try album.songs[0]
        try cloud.shelf.setPicture(try await cover(40), of: .album(try album.id))
        try cloud.shelf.setPicture(try await cover(90), of: .song(song))
        let old: Set<UUID> = cloud.shelf.library.pictures
        await rack.update(from: cloud.shelf)

        try cloud.shelf.setPicture(try await cover(200), of: .album(try album.id))
        try cloud.shelf.remove(song)

        let present: Set<UUID> = cloud.shelf.library.pictures
        #expect(old.count == 2)
        #expect(present.count == 1)
        #expect(old.allSatisfy { picture in (try? cloud.store.picture(picture)) == nil })
        #expect(try present.allSatisfy { picture in try !cloud.store.picture(picture).isEmpty })
        await rack.update(from: cloud.shelf)
        #expect(Set(rack.pictures.keys) == present)
    }

    @Test("[SR-afbc2e/AK-cyvr] keeps no picture for an album that the drummer deleted in the meantime")
    func forgetsLatePicture() async throws {
        try await addAlbum()
        let former: Album = try album
        try cloud.shelf.change { library in library.remove(album: former.id) }

        let name: UUID? = try cloud.shelf.setPicture(try await cover(40), of: .album(former.id))

        #expect(name == nil)
        #expect(cloud.shelf.library.pictures.isEmpty)
    }

    @Test("[SR-afbc2e/AK-qzn9] moves the picture along when the songs of an album name another one")
    func movesPictureAlong() async throws {
        try await addAlbum()
        let picture: Data = try await cover(40)
        try cloud.shelf.setPicture(picture, of: .album(try album.id))

        try writeSong("One", ["TALB": "Live 2026", "TRCK": "1"], picture: nil)
        try await cloud.sync()
        try writeSong("Two", ["TALB": "Live 2026", "TRCK": "2"], picture: nil)
        try await cloud.sync()

        #expect(cloud.albums == ["Live 2026": ["One", "Two"]])
        #expect(try await albumPicture() == picture)
    }

    @Test("shows the picture of the album as long as the app has not read that of the song")
    func bridgesReading() async throws {
        try await addAlbum()
        let picture: Data = try await cover(40)
        try cloud.shelf.setPicture(picture, of: .album(try album.id))
        await rack.update(from: cloud.shelf)

        let song: LibrarySong.ID = try album.songs[0]
        try cloud.shelf.setPicture(try await cover(200), of: .song(song))

        #expect(rack.art(of: song, in: cloud.shelf.library).picture?.file == picture)
    }

    @Test("[SR-4739a4/AK-vnq3] takes the pictures from the recordings, and the first one for the album")
    func showsRecordedPictures() async throws {
        try writeSong("One", ["TALB": "Live", "TRCK": "1"], picture: nil)
        try writeSong("Two", ["TALB": "Live", "TRCK": "2"], picture: 90)
        try writeSong("Three", ["TALB": "Live", "TRCK": "3"], picture: 200)
        try await cloud.sync()

        let pictures: [Data?] = [try await cover(90), try await cover(90), try await cover(200)]
        #expect(try await songPictures() == pictures)
        #expect(try await albumPicture() == pictures[1])
    }

    @Test("[SR-4739a4/AK-pff0] follows the picture in a new recording", arguments: [200, nil])
    func followsRecording(shade: UInt8?) async throws {
        try writeSong("One", ["TALB": "Live", "TRCK": "1"], picture: 90)
        try await cloud.sync()
        #expect(try await songPictures() == [try await cover(90)])

        // The folder tells the versions of a file apart by the second and the length, so this one needs another length.
        try writeSong("One", ["TALB": "Live", "TRCK": "1", "TCON": "Rock"], picture: shade)
        try await cloud.sync()

        var expected: Data?
        if let shade: UInt8 {
            expected = try await cover(shade)
        }
        #expect(try await songPictures() == [expected])
    }

    @Test("[SR-a18511/AK-jx22] draws the cover of an artist from the notes, although all songs have pictures")
    func drawsArtist() async throws {
        try writeSong("One", ["TALB": "Live", "TRCK": "1", "TPE1": "The Oaks"], picture: 90)
        try writeSong("Two", ["TPE1": "The Oaks"], picture: 200)
        try await cloud.sync()
        await rack.update(from: cloud.shelf)
        let library: Library = cloud.shelf.library
        let songs: [LibrarySong.ID] = library.allSongs(of: "The Oaks")

        let art: CoverArt = rack.art(of: songs, in: library)

        #expect(songs.count == 2)
        #expect(songs.allSatisfy { song in rack.art(of: song, in: library).picture != nil })
        #expect(art.picture == nil)
        #expect(art.cover != nil)
    }

    /// Returns the files of the pictures in the quarters of the cover of a playlist, or that of the only one.
    private func quarters(of songs: [LibrarySong.ID]) async -> [Data?] {
        await rack.update(from: cloud.shelf)
        return rack.arts(of: songs, in: cloud.shelf.library).map(\.picture?.file)
    }

    @Test("[SR-a18511/AK-jxyz] shows the picture of two songs once beside a song without one")
    func showsPicturesOfPlaylist() async throws {
        try await addAlbum()
        try writeSong("Single", [:], picture: nil)
        try await cloud.sync()
        let picture: Data = try await cover(40)
        try cloud.shelf.setPicture(picture, of: .album(try album.id))
        let single: LibrarySong = try #require(cloud.shelf.library.singles.first)

        #expect(try await quarters(of: [single.id] + album.songs) == [picture, nil, nil, picture])
        #expect(try await quarters(of: album.songs) == [picture])
        #expect(await quarters(of: [single.id]) == [nil])
        #expect(await quarters(of: []).isEmpty)
    }

    @Test("[SR-a18511/AK-jxyz] shows a picture on the cover of a playlist also if only a late song has one")
    func showsLatePicture() async throws {
        for name: String in ["One", "Two", "Three", "Four", "Five"] {
            try writeSong(name, [:], picture: name == "Five" ? 90 : nil)
            try await cloud.sync()
        }

        let songs: [LibrarySong.ID] = cloud.songs.map(\.id)

        #expect(songs.count == 5)
        #expect(await quarters(of: songs) == [try await cover(90), nil, nil, nil])
    }
}
