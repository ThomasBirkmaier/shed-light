public import struct Foundation.UUID

extension Library {
    /// Names all pictures that the drummer gave to albums and songs.
    ///
    /// The app keeps their files, and those of no other pictures.
    public var pictures: Set<UUID> { Set(albums.compactMap(\.picture) + songs.compactMap(\.picture)) }

    /// Returns the pictures that the drummer gave a song and its album, that of the song first.
    ///
    /// The first one counts, and the second one only if the app cannot read the first one.
    public func pictures(ofSong song: LibrarySong.ID) -> [UUID] {
        [self.song(song)?.picture, album(of: song)?.picture].compactMap(\.self)
    }

    /// Gives a song a picture of its own, or leaves the picture to its album again.
    public mutating func setPicture(_ picture: UUID?, ofSong song: LibrarySong.ID) {
        for index: Int in songs.indices where songs[index].id == song {
            songs[index].picture = picture
        }
    }

    /// Gives an album a picture, or none.
    public mutating func setPicture(_ picture: UUID?, ofAlbum album: Album.ID) {
        for index: Int in albums.indices where albums[index].id == album {
            albums[index].picture = picture
        }
    }

    /// Returns the album that holds a song, or nothing if the song is a single.
    func album(of song: LibrarySong.ID) -> Album? {
        albums.first { album in album.songs.contains(song) }
    }
}
