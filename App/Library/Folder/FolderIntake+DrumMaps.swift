import PracticeCore
import SongFolder

/// Brings drum maps from the folder into the library.
extension FolderIntake {
    /// Notes once after an update which songs have their drum map from the folder.
    ///
    /// An older version of the app did not keep it. If a drum map has changed since, nobody can tell the drums that the
    /// drummer has set from its old version, so none of them counts.
    ///
    /// - Parameter look: The content of the folder.
    /// - Throws: `FolderError.changed` if one of the files is new again, or the error of the system.
    func noteDrumMaps(in look: FolderLook) async throws {
        // An empty list says nothing about the folder, because it can be incomplete.
        guard !memory.knowsMapSources, !look.files.isEmpty else {
            return
        }
        var isComplete: Bool = true
        let maps: [FolderFile] = look.files.filter { file in file.kind == .drumMap && !memory.refuses(file) }
        let newest: [FolderFile] = Dictionary(grouping: maps, by: \.place.folder).values.compactMap { maps in
            maps.max { first, second in first.version.second < second.version.second }
        }
        for file: FolderFile in newest where memory.hasTaken(file) {
            guard file.isHere else {
                await look.source.fetch([file.place])
                isComplete = false
                continue
            }
            let map: DrumMap? = try await read(drumMap: file, of: look)
            if file.place.folders.isEmpty {
                try shelf.change { library in library.folderDrumMap = library.folderDrumMap ?? map }
            } else {
                for song: LibrarySong.ID in songs(under: file, of: look).filter(hasOwnMap) {
                    try shelf.change(song) { record in record.folderDrumMap = map ?? record.drumMap }
                }
            }
        }
        if isComplete {
            // The drum map of these songs is gone, damaged or in a newer version. They follow the next one, as before.
            for song: LibrarySong.ID in memory.songsBelowDrumMaps.intersection(songIDs).filter(hasOwnMap) {
                try shelf.change(song) { record in record.folderDrumMap = record.drumMap }
            }
            var changed: FolderMemory = memory
            changed.knowsMapSources = true
            try keep(changed)
        }
    }

    /// Tells whether a song has a drum map that the drummer gave it, and not the folder.
    private func hasOwnMap(_ song: LibrarySong.ID) -> Bool {
        let record: SongRecord? = try? shelf.record(of: song)
        return record?.drumMap != nil && record?.folderDrumMap == nil
    }

    /// Takes a drum map for the songs below its folder.
    ///
    /// A song keeps the drum map that the drummer gave it. In a drum map from the folder, each key keeps the drum that
    /// the drummer gave it.
    ///
    /// - Parameters:
    ///   - file: The drum map.
    ///   - look: The content of the folder.
    /// - Throws: `FolderError.changed` if the file is new again, or the error of the system.
    func take(drumMap file: FolderFile, of look: FolderLook) async throws {
        guard let map: DrumMap = try await read(drumMap: file, of: look) else {
            var changed: FolderMemory = memory
            changed.refuse(drumMap: file)
            try keep(changed)
            return
        }
        await waitForPause()
        let songs: Set<LibrarySong.ID> = songs(under: file, of: look).filter { song in !hasOwnMap(song) }
        if file.place.folders.isEmpty {
            try shelf.change { library in library.follow(folderDrumMap: map) }
        } else {
            for song: LibrarySong.ID in songs {
                try shelf.change(song) { record in record.follow(folderDrumMap: map) }
            }
        }
        var changed: FolderMemory = memory
        changed.remember(drumMap: file)
        try keep(changed)
        await stage?.refresh(songs, news: "New drum map")
    }

    /// Returns the songs that a drum map holds for.
    private func songs(under map: FolderFile, of look: FolderLook) -> Set<LibrarySong.ID> {
        let all: Set<LibrarySong.ID> = .init(shelf.library.songs.map(\.id))
        let folders: [String] = map.place.folders
        guard !folders.isEmpty else {
            return all
        }
        // The songs in an inner folder keep the drum map of that folder.
        return look.files.filter { file in
            file.kind == .drumMap && file.place.folders != folders && file.place.folders.starts(with: folders)
        }
        .reduce(into: all.intersection(memory.songs(below: folders))) { songs, inner in
            songs.subtract(memory.songs(below: inner.place.folders))
        }
    }

    /// Reads a drum map, or returns nothing if the file holds none.
    private func read(drumMap file: FolderFile, of look: FolderLook) async throws -> DrumMap? {
        try await look.withCopies(of: [file]) { copies in
            try? copies.first.map { copy in ImportFile(url: copy, kind: .drumMap, album: nil) }?.drumMap()
        }
    }

    /// Reads the drum map that holds for some files because of their folder, or returns nothing for that of all songs.
    ///
    /// - Throws: `FolderError.changed` if the drum map is not on the iPhone yet, or the error of the system.
    func drumMap(around folders: [String], of look: FolderLook) async throws -> DrumMap? {
        guard let map: FolderFile = look.drumMap(around: folders, for: memory) else {
            return nil
        }
        guard map.isHere else {
            await look.source.fetch([map.place])
            throw FolderError.changed
        }
        return try await read(drumMap: map, of: look)
    }

    /// Gives a song the drum map of its folder, unless it has one.
    ///
    /// - Returns: Whether the song has got the drum map.
    @discardableResult
    func give(_ map: DrumMap, to song: LibrarySong.ID) throws -> Bool {
        guard try shelf.record(of: song).drumMap == nil else {
            return false
        }
        try shelf.change(song) { record in record.follow(folderDrumMap: map) }
        return true
    }
}
