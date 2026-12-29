import struct Foundation.UUID

/// Finds files that got the places of other ones, such as "Take 1" that became "Take 2" after "Take 2" became "Take 3".
extension FolderMemory {
    /// Finds the place of a file that stood at another one, or returns nothing if it is not clear which file it is.
    ///
    /// The recordings of one export can have the same size and the same time, so their names tell them apart.
    private static func place(of entry: Entry, from old: FilePlace, in files: [FolderFile]) -> FilePlace? {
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

    /// Finds the files that moved to the places of each other, by their old places.
    ///
    /// Each place that such a file left has to hold another one of these files or nothing. If it holds a new export,
    /// the drummer only keeps the old file under another name, and the export belongs to the song.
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
        where entry.kind != .drumMap && present[old] != entry.version {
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
            }
        } while shifts.count < count
        return shifts.filter { old, new in present[old] != nil || shifts[new] != nil }
    }

    /// Tells whether no song uses the file that the app knows at a place, so that a moved file can stand there now.
    func isFree(_ place: FilePlace, for songs: Set<UUID>) -> Bool {
        guard let entry: Entry = entries[place], let song: UUID = entry.song else {
            return entries[place] == nil
        }
        return entry.isReplaced || !songs.contains(song)
    }
}
