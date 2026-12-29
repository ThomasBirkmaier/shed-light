public import struct Foundation.UUID

/// Finds what moved in the folder.
///
/// A file can also have got the place of another one, such as "Take 1" that became "Take 2" after "Take 2" became
/// "Take 3".
extension FolderMemory {
    /// Finds the place of a file that stood at another one, or returns nothing if it is not clear which file it is.
    ///
    /// The recordings of one export can have the same size and the same time, so their names tell them apart.
    static func place(of entry: Entry, from old: FilePlace, in files: [FolderFile]) -> FilePlace? {
        let same: [FolderFile] = files.filter { file in
            file.version == entry.version && file.kind == entry.kind
        }
        let part: RecordingPart? = PartName(old.name).part
        let choices: [[FolderFile]] = [
            same.filter { file in file.place.fileName == old.fileName }, same,
            same.filter { file in PartName(file.place.name).part == part }
        ]
        return choices.first { files in files.count == 1 }?.first?.place
    }

    /// Tells whether the places of files go on from one to the next until the first one comes again.
    private static func isInRing(_ start: FilePlace, of shifts: [FilePlace: FilePlace]) -> Bool {
        var place: FilePlace? = shifts[start]
        for _: FilePlace in shifts.keys where place != start {
            place = place.flatMap { place in shifts[place] }
        }
        return place == start
    }

    /// Finds the files that moved to the places of each other, by their old places.
    ///
    /// Each place that such a file left has to hold another one of these files or nothing. If it holds a new export,
    /// the drummer only keeps the old file under another name, and the export belongs to the song. A file with a wrong
    /// name that the drummer has corrected is no such file either, because its song has to take what has the name now.
    ///
    /// - Parameters:
    ///   - files: All files in the folder.
    ///   - songs: The songs of the library.
    /// - Returns: The new places, without those of files that moved to a free place on their own.
    func shifts(in files: [FolderFile], for songs: Set<UUID>) -> [FilePlace: FilePlace] {
        let present: [FilePlace: FileVersion] = .init(
            files.map { file in (file.place, file.version) }
        ) { first, _ in first }
        let open: [FolderFile] = files.filter { file in entries[file.place]?.version != file.version }
        var targets: [FilePlace: FilePlace] = [:]
        for (old, entry): (FilePlace, Entry) in entries
        where entry.kind != .drumMap && entry.version != .unknown && present[old] != entry.version {
            targets[old] = Self.place(of: entry, from: old, in: open)
        }
        let uses: [FilePlace: Int] = .init(targets.values.map { place in (place, 1) }, uniquingKeysWith: +)
        var shifts: [FilePlace: FilePlace] = targets.filter { _, new in uses[new] == 1 }
        var count: Int
        repeat {
            count = shifts.count
            let taken: Set<FilePlace> = .init(shifts.values)
            shifts = shifts.filter { old, new in
                (present[old] == nil || taken.contains(old))
                    && (shifts[new] != nil || isFree(new, for: songs))
                    && !isCorrection(from: old, to: new, among: shifts, present: Set(present.keys))
            }
        } while shifts.count < count
        return shifts.filter { old, new in present[old] != nil || shifts[new] != nil }
    }

    /// Tells whether the drummer has given a file another name because the old one was wrong.
    ///
    /// That is so if two recordings of one song have swapped their names, or a single file of a song with that of
    /// another one, while the other files of the song keep their names.
    private func isCorrection(
        from old: FilePlace,
        to new: FilePlace,
        among shifts: [FilePlace: FilePlace],
        present: Set<FilePlace>
    ) -> Bool {
        guard let entry: Entry = entries[old], let song: UUID = entry.song else {
            return false
        }
        if let other: Entry = entries[new], other.song == song {
            let isBothUsed: Bool = !entry.isReplaced && !other.isReplaced
            return isBothUsed || entry.kind == .audio && PartName(old.name).part != PartName(new.name).part
        }
        guard Self.isInRing(old, of: shifts) else {
            return false
        }
        let places: [FilePlace] = files(of: song)
            .filter { _, entry in !entry.isReplaced }
            .map(\.key)
            .filter { place in shifts[place] != nil || present.contains(place) }
        let names: Set<SongName> = .init(places.map { place in SongName(of: shifts[place] ?? place) })
        return names.count > Set(places.map(SongName.init)).count
    }

    /// Tells whether no song uses the file that the app knows at a place, so that a moved file can stand there now.
    func isFree(_ place: FilePlace, for songs: Set<UUID>) -> Bool {
        guard let entry: Entry = entries[place], let song: UUID = entry.song else {
            return entries[place] == nil
        }
        return entry.isReplaced || !songs.contains(song)
    }

    /// Finds the places of a deleted song at which files of other songs stand now.
    ///
    /// The app may still have to follow such a file there, or the deleted song took it before. In this second case,
    /// the file goes back only to a song that misses files in the folder and then has all of them again under one
    /// name. This can be wrong for a song that is an exact copy of the deleted one and whose own files are gone: the
    /// app cannot tell its files from those that always stood there.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - candidates: The files at the places in question.
    ///   - files: All files in the folder.
    ///   - songs: The other songs of the library.
    /// - Returns: The entries with which the app follows these files to the places.
    func lostEntries(
        of song: UUID,
        to candidates: [FolderFile],
        in files: [FolderFile],
        for songs: Set<UUID>
    ) -> [FilePlace: Entry] {
        let present: Set<FilePlace> = .init(files.map(\.place))
        let own: [FolderFile] = candidates.filter { file in entries[file.place]?.song == song }
        var followed: Self = self
        _ = followed.follow(files, for: songs)
        let places: Set<FilePlace> = .init(own.map(\.place))
        let moved: Set<FilePlace> = places.filter { place in followed.entries[place]?.song != song }
        let missing: Set<FilePlace> = .init(followed.entries.keys).subtracting(present)
        let incomplete: Set<UUID> = songs.intersection(followed.usedPlaces(among: missing).keys)
        let equal: [FolderFile] = own.filter { file in
            entries[file.place]?.version == file.version && !moved.contains(file.place)
        }
        var taken: Set<FilePlace> = .init(equal.map(\.place))
        var open: [FilePlace: Entry]
        var count: Int
        repeat {
            // Without a place that turns out to belong to the deleted song, the other files can lead elsewhere.
            count = taken.count
            open = entries
            for place: FilePlace in taken {
                open[place]?.version = .impossible
            }
            followed = Self(entries: open)
            _ = followed.follow(files, for: songs)
            let found: Set<UUID> = incomplete.intersection(followed.songsUnderOneName(in: present))
            taken = taken.filter { place in followed.entries[place]?.song.map(found.contains) ?? false }
        } while taken.count < count
        return open.filter { place, _ in moved.contains(place) || taken.contains(place) }
    }

    /// Finds the songs whose files are all in the folder and have one name there.
    private func songsUnderOneName(in present: Set<FilePlace>) -> [UUID] {
        usedPlaces(among: Set(entries.keys)).compactMap { song, places in
            present.isSuperset(of: places) && Set(places.map(SongName.init)).count == 1 ? song : nil
        }
    }

    /// Finds the files that each song uses.
    ///
    /// - Parameter places: The places that count.
    /// - Returns: The places of the files by the song.
    func usedPlaces(among places: Set<FilePlace>) -> [UUID: [FilePlace]] {
        entries.reduce(into: [:]) { used, element in
            if let song: UUID = element.value.song, !element.value.isReplaced, places.contains(element.key) {
                used[song, default: []].append(element.key)
            }
        }
    }

    /// Finds out whether a song belongs to another album since it took new files, or returns nothing if it does not.
    ///
    /// The drummer can put one file of a song into another folder and export the other one there anew. A song to which
    /// somebody gave files from elsewhere stays in its album.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - change: The new files.
    ///   - earlier: What the library took before.
    /// - Returns: The move of the song.
    public func move(of song: UUID, with change: SongChange, since earlier: Self) -> SongMove? {
        let old: [FilePlace] = earlier.usedPlaces(among: Set(earlier.entries.keys))[song] ?? []
        let new: [FilePlace] = usedPlaces(among: Set(entries.keys))[song] ?? []
        return SongMove(of: song, from: old, to: new).flatMap { move in
            change.choices.isEmpty && move.changesAlbum ? move : nil
        }
    }

    /// Finds the songs around whose files the folders or their drum maps are others now.
    ///
    /// - Parameters:
    ///   - songs: The songs of which a file has moved.
    ///   - old: The places of the files that each song used before.
    ///   - new: The places of the files that each song uses now, without those that are missing.
    ///   - mapFolders: The folders into which a drum map has moved.
    /// - Returns: The songs with their places, in an order that is always the same.
    func moves(
        of songs: Set<UUID>,
        from old: [UUID: [FilePlace]],
        to new: [UUID: [FilePlace]],
        besideMapsIn mapFolders: [[String]]
    ) -> [SongMove] {
        new.sorted { first, second in first.key.uuidString < second.key.uuidString }
            .compactMap { song, places in
                SongMove(of: song, from: old[song] ?? [], to: places)
            }
            .filter { move in
                songs.contains(move.song) && move.changesFolders
                    || mapFolders.contains { folders in move.newFolders.starts(with: folders) }
            }
    }
}
