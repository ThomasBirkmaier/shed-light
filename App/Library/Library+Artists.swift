import Foundation
import PracticeCore

/// What the pages show of the artists.
extension Library {
    /// Tells whether the pages name the artists.
    ///
    /// The name of a single one would stand everywhere and say nothing.
    var namesArtists: Bool { artists.count > 1 }

    /// The artists in the order of their names.
    var artistsByName: [String] {
        artists.sorted { first, second in first.localizedStandardCompare(second) == .orderedAscending }
    }

    /// Returns the name of an artist as the library writes it, or nothing if it has nothing of this artist.
    func knownArtist(_ name: String?) -> String? {
        artists.first { artist in artist.lowercased() == name?.lowercased() }
    }

    /// Returns all songs of an artist, those on the albums first, without the guests there.
    func allSongs(of artist: String) -> [LibrarySong.ID] {
        let songs: [LibrarySong.ID] = albums(of: artist).flatMap(\.songs) + songs(of: artist).map(\.id)
        return songs.filter { song in self.artist(ofSong: song)?.lowercased() == artist.lowercased() }
    }

    /// Returns the songs of an artist that are on none of the artist's albums, in the order of their titles.
    func singlesByTitle(of artist: String) -> [LibrarySong] {
        songs(of: artist).sorted { first, second in
            first.title.localizedStandardCompare(second.title) == .orderedAscending
        }
    }

    /// Tells how much the library has of an artist, such as `2 albums, 14 songs`.
    func extent(ofArtist artist: String) -> String {
        let albumCount: Int = albums(of: artist).count
        let songCount: String = allSongs(of: artist).count.counting("song")
        return albumCount == 0 ? songCount : "\(albumCount.counting("album")), \(songCount)"
    }

    /// Tells where a song comes from: its artist and its album.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - artist: The artist that the page tells already, or nothing.
    /// - Returns: The words, or nothing if there is nothing to tell.
    func origin(of song: LibrarySong.ID, besides artist: String?) -> String? {
        let own: String? = namesArtists ? knownArtist(self.artist(ofSong: song)) : nil
        let shown: String? = own?.lowercased() == artist?.lowercased() ? nil : own
        let words: [String] = [shown, album(of: song)?.name].compactMap(\.self)
        return words.isEmpty ? nil : words.joined(separator: ", ")
    }

    /// Returns the artist of a song on an album of someone else, or nothing if it is the one of the album.
    func guest(of song: LibrarySong.ID) -> String? {
        guard namesArtists else {
            return nil
        }
        let own: String? = knownArtist(artist(ofSong: song))
        let shared: String? = album(of: song).flatMap { album in knownArtist(artist(ofAlbum: album.id)) }
        return own == shared ? nil : own
    }

    /// Writes the name of an artist the same way everywhere, as the drummer wrote it last.
    mutating func respell(_ artist: String) {
        for album: Album in albums where album.artist?.lowercased() == artist.lowercased() {
            setArtist(artist, ofAlbum: album.id)
        }
        for song: LibrarySong in songs where song.artist?.lowercased() == artist.lowercased() {
            setArtist(artist, ofSong: song.id)
        }
    }
}
