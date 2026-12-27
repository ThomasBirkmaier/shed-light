import PracticeCore
import Testing

@testable import ShedLight

/// Checks which artist a song gets from the tags of its recording.
@Suite("Artists from the recordings")
struct ArtistTagTests {
    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    @Test("[SR-046978/AK-crj9] takes the artist of the album, or else the one of the song")
    func readsArtists() async throws {
        try writeSong("One", ["TPE1": "The Oaks", "TPE2": "The Oaks", "TALB": "Live"])
        try writeSong("Two", ["TPE1": "The Oaks with Ash", "TPE2": "The Oaks", "TALB": "Live"])
        try writeSong("Three", ["TPE1": "Birch"])
        try await cloud.sync()

        let library: Library = cloud.shelf.library
        let album: Album = try #require(library.albums.first)
        #expect(Set(library.songs(album.songs).map(\.title)) == ["One", "Two"])
        #expect(library.artist(ofAlbum: album.id) == "The Oaks")
        #expect(library.singles.map { song in library.artist(ofSong: song.id) } == ["Birch"])
        #expect(library.artists == ["The Oaks", "Birch"])
    }

    @Test("[SR-046978/AK-xjvx] fills in a missing artist and keeps the one that the drummer entered")
    func keepsEnteredArtist() async throws {
        try writeSong("One", [:])
        try writeSong("Two", [:])
        try await cloud.sync()
        let two: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Two" }?.id)
        try cloud.shelf.change { library in library.setArtist("Mine", ofSong: two) }

        try writeSong("One", ["TPE1": "Birch"])
        try writeSong("Two", ["TPE1": "Birch"])
        try await cloud.sync()

        #expect(artist(of: "One") == "Birch")
        #expect(artist(of: "Two") == "Mine")
    }

    /// Returns the artist of the song with a title.
    private func artist(of title: String) -> String? {
        cloud.songs.first { song in song.title == title }
            .flatMap { song in cloud.shelf.library.artist(ofSong: song.id) }
    }

    /// Writes the files of a song whose recording has tags.
    private func writeSong(_ name: String, _ tags: KeyValuePairs<String, String>) throws {
        try cloud.writeScore("\(name).mid", bars: 2, keys: [])
        try cloud.write(MP3File.bytes(tags), to: "\(name).mp3")
    }
}
