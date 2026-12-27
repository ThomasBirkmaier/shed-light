import Foundation
import Testing

@testable import PracticeCore

/// Checks which pictures the songs and albums have.
@Suite
struct PictureTests {
    /// Names the picture of the album, that of the song, and one that comes later.
    private static let pictures: [UUID] = [UUID(), UUID(), UUID()]

    /// A library with two songs in an album; the album and the second song have a picture.
    private static let library: Library = {
        var result = Library.empty
        let album = result.album(named: "Album")
        let summary = SongSummary(of: Sketch.threeSections.song)
        for name in ["One", "Two"] {
            _ = result.importSong(fileName: name, summary: summary, into: album)
        }
        result.setPicture(pictures[0], ofAlbum: album)
        result.setPicture(pictures[1], ofSong: result.songs[1].id)
        return result
    }()

    /// The songs of this library.
    private static let songs: [LibrarySong.ID] = library.songs.map(\.id)

    @Test("[SR-afbc2e/AK-cm0y] takes the picture of a song before that of its album")
    func ownFirst() {
        #expect(Self.library.pictures(ofSong: Self.songs[0]) == [Self.pictures[0]])
        #expect(Self.library.pictures(ofSong: Self.songs[1]) == [Self.pictures[1], Self.pictures[0]])
    }

    @Test("[SR-afbc2e/AK-sfb0] gives a song without its own picture that of its album again")
    func takenAway() {
        var library = Self.library
        library.setPicture(nil, ofSong: Self.songs[1])
        #expect(library.pictures(ofSong: Self.songs[1]) == [Self.pictures[0]])

        library.setPicture(nil, ofAlbum: library.albums[0].id)
        #expect(library.pictures(ofSong: Self.songs[1]).isEmpty)
    }

    @Test("[SR-afbc2e/AK-pq85] names only the pictures that an album or a song still has")
    func used() {
        var library = Self.library
        #expect(library.pictures == Set(Self.pictures[...1]))

        library.setPicture(Self.pictures[2], ofAlbum: library.albums[0].id)
        library.remove(song: Self.songs[1])
        #expect(library.pictures == [Self.pictures[2]])

        library.remove(album: library.albums[0].id)
        #expect(library.pictures.isEmpty)
    }

    @Test("[SR-afbc2e/AK-jw0y] stores the pictures, and reads a library that has none")
    func stored() throws {
        let encoder = JSONEncoder()
        // In this order another entry follows each picture.
        encoder.outputFormatting = .sortedKeys
        let stored = try encoder.encode(Self.library)
        #expect(try JSONDecoder().decode(Library.self, from: stored) == Self.library)

        // A library of an earlier version of the app does not mention pictures.
        let text = try #require(String(bytes: stored, encoding: .utf8))
        let earlier = Self.pictures.reduce(text) { rest, picture in
            rest.replacing("\"picture\":\"\(picture.uuidString)\",", with: "")
        }
        let restored = try JSONDecoder().decode(Library.self, from: Data(earlier.utf8))
        #expect(!earlier.contains("picture"))
        #expect(restored.songs.map(\.title) == ["One", "Two"])
        #expect(restored.pictures.isEmpty)
    }
}
