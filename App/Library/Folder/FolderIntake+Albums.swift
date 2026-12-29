import PracticeCore
import SongFolder

/// Puts the songs from the folder into their albums.
///
/// The folder that the files stand in counts first. At the top of the folder of the app, the recording tells the album.
extension FolderIntake {
    /// A place in the library.
    struct Spot {
        /// The album that the song stood in while the app read its files, or nothing for a single song.
        let oldAlbum: String?
        /// The album that the song belongs to now, or nothing for a single song.
        let album: String?
        /// The place in the album, or nothing for the end.
        let place: Int?
    }

    /// Renames each album whose songs have all moved to the same new folder.
    ///
    /// The album stays the same one then, so it keeps its artist and its place in the library.
    private static func renameAlbums(in library: inout Library, by moves: [LibrarySong.ID: SongMove]) {
        for album: Album in library.albums {
            let names: Set<String?> = .init(
                album.songs.map { song in
                    moves[song].flatMap { move in
                        move.oldAlbums.contains(album.name) ? move.newAlbum : nil
                    }
                }
            )
            if names.count == 1, let name: String = names.first.flatMap(\.self) {
                library.rename(album: album.id, to: name)
            }
        }
    }

    /// Puts a song into the album in whose folder its files stand now, unless the drummer chose another one for it.
    ///
    /// - Parameters:
    ///   - move: The move of the files.
    ///   - library: The library with the song.
    ///   - recordedAlbum: The album that the recording of the song names, or nothing.
    private static func follow(_ move: SongMove, in library: inout Library, recordedAlbum: String?) {
        guard library.song(move.song) != nil else {
            // The drummer has deleted the song while the app read its recording.
            return
        }
        let album: String? = library.albumName(of: move.song)
        // A song from the top can stand in the album that its recording names.
        let comesFromTop: Bool = move.oldAlbums.contains(nil) && album == recordedAlbum
        if comesFromTop || move.oldAlbums.contains(album) {
            library.move(move.song, toAlbumNamed: move.newAlbum ?? recordedAlbum)
        }
    }

    /// Moves songs to other albums after the drummer has moved their files.
    ///
    /// A song without a drum map of its own gets that of its folder, if the song or the drum map is new there.
    ///
    /// - Throws: `FolderError.changed` if a drum map is not here yet, or the error of a store that is full.
    func follow(_ look: FolderLook) async throws {
        var expected: FolderMemory = memory
        var maps: [LibrarySong.ID: DrumMap] = [:]
        var recordedAlbums: [LibrarySong.ID: String] = [:]
        for move: SongMove in expected.follow(look.files, for: songIDs) {
            if (try? shelf.record(of: move.song).drumMap) == nil {
                maps[move.song] = try await drumMap(around: move.newFolders, of: look)
            }
            recordedAlbums[move.song] = await shelf.tags(of: move.song).album
        }
        if !maps.isEmpty {
            await waitForPause()
        }
        // The drummer can have deleted a song in the meantime.
        var followed: FolderMemory = memory
        let moves: [LibrarySong.ID: SongMove] = .init(
            uniqueKeysWithValues: followed.follow(look.files, for: songIDs)
                .filter(\.changesAlbum)
                .map { move in (move.song, move) }
        )
        try shelf.change { library in
            Self.renameAlbums(in: &library, by: moves)
            // This order keeps that of the songs in their album.
            for song: LibrarySong.ID in library.albums.flatMap(\.songs) + library.singles.map(\.id) {
                if let move: SongMove = moves[song] {
                    Self.follow(move, in: &library, recordedAlbum: recordedAlbums[song])
                }
            }
        }
        let changed: [LibrarySong.ID] = try maps.filter { song, map in
            try shelf.library.song(song) != nil && give(map, to: song)
        }
        .map(\.key)
        if followed != memory {
            try keep(followed)
            hasNames = false
        }
        if !changed.isEmpty {
            await stage?.refresh(Set(changed), news: "New drum map")
        }
    }

    /// Moves a song to another album if all of its files stand there since it took new ones.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - change: The new files.
    ///   - earlier: What the library took before.
    /// - Throws: The error of a store that is full.
    func follow(_ song: LibrarySong.ID, with change: SongChange, since earlier: FolderMemory) async throws {
        guard let move: SongMove = memory.move(of: song, with: change, since: earlier) else {
            return
        }
        let recordedAlbum: String? = await shelf.tags(of: song).album
        try shelf.change { library in Self.follow(move, in: &library, recordedAlbum: recordedAlbum) }
    }

    /// Finds out where a song belongs with its new files.
    ///
    /// - Parameters:
    ///   - draft: What the app has read.
    ///   - change: The files.
    /// - Returns: The album and the place in it, or nothing if the song stays where it is.
    func spot(for draft: ImportDraft, after change: SongChange) async -> Spot? {
        guard let song: LibrarySong.ID = change.song else {
            return Spot(oldAlbum: nil, album: draft.album, place: await place(of: draft))
        }
        // The recording of the band counts more than that of the drums.
        guard change.album == nil, draft.audio == draft.files.audio,
            let album: String = draft.tags?.album
        else {
            return nil
        }
        // A song that is not in the album of its recording got its album from the drummer and stays there.
        let oldAlbum: String? = await shelf.tags(of: song).album
        return album == oldAlbum
            ? nil
            : Spot(oldAlbum: oldAlbum, album: album, place: await place(of: draft))
    }

    /// Puts a song into its album.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - spot: Where the song belongs.
    ///   - isNew: Tells whether the song has just come in from the folder.
    /// - Throws: The error of a store that is full.
    func move(_ song: LibrarySong.ID, to spot: Spot, isNew: Bool) throws {
        guard isNew || shelf.library.albumName(of: song) == spot.oldAlbum else {
            return
        }
        try shelf.change { library in
            library.move(song, toAlbumNamed: spot.album)
            if let place: Int = spot.place, let album: String = spot.album {
                library.move(song, to: library.album(named: album), at: place)
            }
        }
    }

    /// Finds the place that the track of a song gives it in its album, or returns nothing for the end.
    private func place(of draft: ImportDraft) async -> Int? {
        await shelf.place(ofTrack: draft.tags?.track, inAlbumNamed: draft.album)
    }
}
