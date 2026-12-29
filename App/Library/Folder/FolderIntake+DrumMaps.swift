import PracticeCore
import SongFolder

/// Brings drum maps from the folder into the library.
extension FolderIntake {
    /// Takes a drum map for the songs below its folder.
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
        let songs: Set<LibrarySong.ID> = songs(under: file, of: look)
        if file.place.folders.isEmpty {
            try shelf.change { library in library.drumMap = map }
        } else {
            for song: LibrarySong.ID in songs {
                try shelf.setDrumMap(map, of: song)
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

    /// Gives a song the drum map of its folder, unless it has one of its own.
    ///
    /// - Returns: Whether the song has got the drum map.
    @discardableResult
    func give(_ map: DrumMap, to song: LibrarySong.ID) throws -> Bool {
        guard try shelf.record(of: song).drumMap == nil else {
            return false
        }
        try shelf.setDrumMap(map, of: song)
        return true
    }
}
