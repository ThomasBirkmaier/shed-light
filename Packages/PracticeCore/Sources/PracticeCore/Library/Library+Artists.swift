extension Library {
    /// The artists of all albums and songs, each one once, those of the albums first.
    ///
    /// Two names are the same artist if they differ only in upper and lower case.
    public var artists: [String] {
        let names: [String?] = albums.map { album in artist(ofAlbum: album.id) } + songs.map(\.artist)
        var known: Set<String> = []
        return names.compactMap(\.self).filter { name in known.insert(name.lowercased()).inserted }
    }

    /// Returns the text without the spaces around it, or nothing if it holds no name.
    private static func name(in text: String?) -> String? {
        let start: Substring = (text ?? "").drop(while: \.isWhitespace)
        return start.lastIndex { character in !character.isWhitespace }.map { end in String(start[...end]) }
    }

    /// Tells whether two names are the same artist.
    private static func isSame(_ first: String?, _ second: String?) -> Bool {
        first?.lowercased() == second?.lowercased()
    }

    /// Returns the artist of a song, or nothing if it is not known.
    ///
    /// It is the one that the song has itself, or else the one of its album.
    public func artist(ofSong song: LibrarySong.ID) -> String? {
        self.song(song)?.artist ?? album(of: song).flatMap { album in artist(ofAlbum: album.id) }
    }

    /// Returns the artist of an album, or nothing if it is not known.
    ///
    /// It is the one that the album has itself, or else the one that all of its songs name.
    public func artist(ofAlbum album: Album.ID) -> String? {
        guard let known: Album = albums.first(where: { other in other.id == album }) else {
            return nil
        }
        if let artist: String = known.artist {
            return artist
        }
        let names: [String?] = songs(known.songs).map(\.artist)
        let shared: String? = names.first.flatMap(\.self)
        return names.allSatisfy { name in Self.isSame(name, shared) } ? shared : nil
    }

    /// Returns the albums of an artist in the order in which they came into the library.
    public func albums(of artist: String) -> [Album] {
        albums.filter { album in Self.isSame(self.artist(ofAlbum: album.id), artist) }
    }

    /// Returns the songs of an artist that are in none of `albums(of:)`.
    public func songs(of artist: String) -> [LibrarySong] {
        let inAlbums: Set<LibrarySong.ID> = Set(albums(of: artist).flatMap(\.songs))
        return songs.filter { song in !inAlbums.contains(song.id) && Self.isSame(song.artist, artist) }
    }

    /// Gives a song an artist of its own, or leaves the artist to its album again.
    public mutating func setArtist(_ artist: String?, ofSong song: LibrarySong.ID) {
        let name: String? = Self.name(in: artist)
        let isKnown: Bool = Self.isSame(name, album(of: song)?.artist)
        for index: Int in songs.indices where songs[index].id == song {
            songs[index].artist = isKnown ? nil : name
        }
    }

    /// Gives an album an artist, or none.
    ///
    /// The songs go along, except those that have an artist other than the album.
    public mutating func setArtist(_ artist: String?, ofAlbum album: Album.ID) {
        let name: String? = Self.name(in: artist)
        let former: String? = self.artist(ofAlbum: album)
        for index: Int in albums.indices where albums[index].id == album {
            albums[index].artist = name
            for song: LibrarySong in songs(albums[index].songs)
            where Self.isSame(song.artist, former) || Self.isSame(song.artist, name) {
                setArtist(nil, ofSong: song.id)
            }
        }
    }

    /// Returns the album that holds a song, or nothing if the song is a single.
    private func album(of song: LibrarySong.ID) -> Album? {
        albums.first { album in album.songs.contains(song) }
    }
}
