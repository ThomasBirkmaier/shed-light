public import struct Foundation.UUID

/// All songs of the drummer with the albums and the performances that they belong to.
public struct Library: Hashable, Codable, Sendable {
    private enum CodingKeys: String, CodingKey {
        case albums
        case drumMap
        case folderDrumMap
        case gigs
        case songs
        case version
    }

    /// The version of the stored form.
    ///
    /// Version 1 also had the progress of each song.
    public static let version: Int = 2

    /// A library without songs.
    public static let empty: Self = .init()

    /// The songs in the order in which they came into the library.
    public internal(set) var songs: [LibrarySong] = []

    /// The albums in the order in which they came into the library.
    public internal(set) var albums: [Album] = []

    /// The performances in the order in which they came into the library.
    public private(set) var gigs: [Gig] = []

    /// The map for the keys of every MIDI file whose song has no map of its own.
    public var drumMap: DrumMap = .generalMIDI

    /// The drum map at the top of the folder of the app, without the changes of the drummer.
    ///
    /// It is missing if there is none, or if an older version of the app took it.
    public var folderDrumMap: DrumMap?

    /// The songs that belong to no album.
    public var singles: [LibrarySong] {
        let inAlbums: Set<LibrarySong.ID> = Set(albums.flatMap(\.songs))
        return songs.filter { song in !inAlbums.contains(song.id) }
    }

    /// Tells whether each part exists once, each song is in one album at most and no part names a song that is missing.
    private var isConsistent: Bool {
        let known: Set<LibrarySong.ID> = Set(songs.map(\.id))
        let inAlbums: [LibrarySong.ID] = albums.flatMap(\.songs)
        return known.count == songs.count
            && Set(albums.map(\.id)).count == albums.count
            && Set(gigs.map(\.id)).count == gigs.count
            && Set(inAlbums).count == inAlbums.count
            && gigs.allSatisfy { gig in Set(gig.songs).count == gig.songs.count }
            && known.isSuperset(of: inAlbums + gigs.flatMap(\.songs))
    }

    private init() {
        // A new library is empty.
    }

    /// Reads a stored library and refuses one that contradicts itself.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let storedVersion: Int = try container.decode(Int.self, forKey: .version)
        guard storedVersion <= Self.version else {
            throw StoredDataError.newerVersion(storedVersion)
        }
        songs = try container.decode([LibrarySong].self, forKey: .songs)
        albums = try container.decode([Album].self, forKey: .albums)
        gigs = try container.decode([Gig].self, forKey: .gigs)
        drumMap = try container.decode(DrumMap.self, forKey: .drumMap)
        folderDrumMap = try container.decodeIfPresent(DrumMap.self, forKey: .folderDrumMap)
        guard isConsistent else {
            throw DecodingError.dataCorrupted(
                .init(
                    codingPath: decoder.codingPath,
                    debugDescription: "The library contradicts itself."
                )
            )
        }
    }

    /// Writes the library with its version.
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.version, forKey: .version)
        try container.encode(songs, forKey: .songs)
        try container.encode(albums, forKey: .albums)
        try container.encode(gigs, forKey: .gigs)
        try container.encode(drumMap, forKey: .drumMap)
        try container.encodeIfPresent(folderDrumMap, forKey: .folderDrumMap)
    }

    /// Returns the song with the given identity, or nothing if the library does not hold it.
    public func song(_ id: LibrarySong.ID) -> LibrarySong? { songs.first { song in song.id == id } }

    /// Returns the given songs in their order.
    public func songs(_ ids: [LibrarySong.ID]) -> [LibrarySong] { ids.compactMap(song) }

    /// Takes the drum map at the top of the folder of the app.
    ///
    /// Each key that the drummer has given another drum than its last version keeps that one.
    public mutating func follow(folderDrumMap map: DrumMap) {
        drumMap = map.keepingChanges(of: drumMap, since: folderDrumMap)
        folderDrumMap = map
    }

    // MARK: Songs

    /// Returns the songs of an album, or the singles, that come from files with the given name.
    public func songs(fromFiles fileName: String, in album: Album.ID?) -> [LibrarySong] {
        let neighbors: [LibrarySong] =
            albums.first { other in other.id == album }.map { album in songs(album.songs) } ?? singles
        return neighbors.filter { song in song.fileName == fileName }
    }

    /// Adds a song to the end of an album, or as a single, and returns its identity.
    ///
    /// If the album already holds a song from files with the same name, or if a single does, that song keeps its
    /// identity and its title and gets the new summary. If several songs there have the name, the files make a new
    /// song. To replace one of `songs(fromFiles:in:)` instead, use `update(_:summary:)`.
    public mutating func importSong(
        fileName: String,
        summary: SongSummary,
        into album: Album.ID?
    ) -> LibrarySong.ID {
        let known: [LibrarySong] = songs(fromFiles: fileName, in: album)
        if let only: LibrarySong = known.first, known.count == 1 {
            update(only.id, summary: summary)
            return only.id
        }
        let song: LibrarySong = .init(id: UUID(), fileName: fileName, title: fileName, summary: summary)
        songs.append(song)
        for index: Int in albums.indices where albums[index].id == album {
            albums[index].songs.append(song.id)
        }
        return song.id
    }

    /// Gives a song a new summary.
    public mutating func update(_ song: LibrarySong.ID, summary: SongSummary) {
        for index: Int in songs.indices where songs[index].id == song {
            songs[index].summary = summary
        }
    }

    /// Gives a song another title.
    ///
    /// The name of its files stays, so a new export still finds it.
    public mutating func rename(song: LibrarySong.ID, to title: String) {
        for index: Int in songs.indices where songs[index].id == song {
            songs[index].title = title
        }
    }

    /// Notes that the files of a song have another common name now.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - fileName: The new name without the extensions.
    ///   - hasOwnTitle: Tells whether the title comes from somewhere else, also if it is the same as the old name.
    ///     Otherwise, a title that is still the name of the files goes along.
    public mutating func renameFiles(of song: LibrarySong.ID, to fileName: String, hasOwnTitle: Bool) {
        for index: Int in songs.indices where songs[index].id == song {
            if !hasOwnTitle, songs[index].title == songs[index].fileName {
                songs[index].title = fileName
            }
            songs[index].fileName = fileName
        }
    }

    /// Moves a song to a place in an album, or makes it a single.
    ///
    /// The song keeps its artist.
    public mutating func move(_ song: LibrarySong.ID, to album: Album.ID?, at place: Int) {
        guard self.song(song) != nil else {
            return
        }
        let artist: String? = artist(ofSong: song)
        for index: Int in albums.indices {
            albums[index].songs.removeAll { other in other == song }
            if albums[index].id == album {
                let end: Int = albums[index].songs.count
                albums[index].songs.insert(song, at: place.clamped(to: 0...end))
            }
        }
        setArtist(artist, ofSong: song)
    }

    /// Takes a song out of the library, its album and all performances.
    public mutating func remove(song: LibrarySong.ID) {
        songs.removeAll { other in other.id == song }
        for index: Int in albums.indices {
            albums[index].songs.removeAll { other in other == song }
        }
        for index: Int in gigs.indices {
            gigs[index].songs.removeAll { other in other == song }
        }
    }

    // MARK: Albums

    /// Returns the album with the given name and adds it if there is none.
    public mutating func album(named name: String) -> Album.ID {
        if let known: Album = albums.first(where: { album in album.name == name }) {
            return known.id
        }
        let album: Album = .init(id: UUID(), name: name, songs: [])
        albums.append(album)
        return album.id
    }

    /// Gives an album another name and tells whether that worked.
    ///
    /// A name that another album has stays with that one, because an import finds an album by its name.
    @discardableResult
    public mutating func rename(album: Album.ID, to name: String) -> Bool {
        guard let index: Int = albums.firstIndex(where: { other in other.id == album }),
            !albums.contains(where: { other in other.id != album && other.name == name })
        else {
            return false
        }
        albums[index].name = name
        return true
    }

    /// Takes an album out of the library.
    ///
    /// Its songs stay as singles and keep their artist.
    public mutating func remove(album: Album.ID) {
        let former: Self = self
        albums.removeAll { other in other.id == album }
        for song: LibrarySong.ID in former.albums.filter({ other in other.id == album }).flatMap(\.songs) {
            setArtist(former.artist(ofSong: song), ofSong: song)
        }
    }

    // MARK: Performances

    /// Adds a performance and returns its identity.
    public mutating func addGig(named name: String) -> Gig.ID {
        let gig: Gig = .init(id: UUID(), name: name, songs: [])
        gigs.append(gig)
        return gig.id
    }

    /// Gives a performance another name.
    public mutating func rename(gig: Gig.ID, to name: String) {
        for index: Int in gigs.indices where gigs[index].id == gig {
            gigs[index].name = name
        }
    }

    /// Gives a performance its songs in their order.
    ///
    /// A song that the library does not hold or that comes again is left out.
    public mutating func setSongs(_ songs: [LibrarySong.ID], of gig: Gig.ID) {
        var known: Set<LibrarySong.ID> = []
        let kept: [LibrarySong.ID] = songs.filter { song in
            self.song(song) != nil && known.insert(song).inserted
        }
        for index: Int in gigs.indices where gigs[index].id == gig {
            gigs[index].songs = kept
        }
    }

    /// Takes a performance out of the library.
    ///
    /// Its songs stay.
    public mutating func remove(gig: Gig.ID) {
        gigs.removeAll { other in other.id == gig }
    }
}
