public import struct Foundation.UUID

/// Remembers what the library took from each file in the folder, so that only what is new comes in.
///
/// It forgets no file that is missing in the folder: a list of files can be incomplete, and the library keeps its songs
/// anyway.
public struct FolderMemory: Hashable, Sendable {
    /// What the library took from a file.
    struct Entry: Hashable, Codable, Sendable {
        /// The version of the file.
        var version: FileVersion
        /// What the file is for its song, or nothing for a drum map.
        let part: SongPart?
        /// The song that took the file, or nothing for a drum map.
        ///
        /// Files of a song that the library does not hold belonged to a deleted song, or the app could not read them.
        let song: UUID?
        /// Tells whether the app could not read this version.
        var isRefused: Bool = false
        /// Tells whether another file took the place of this one, which counts again only if it is the better one.
        var isReplaced: Bool = false
        /// When the version changed that the song took last, if the app cannot read this one.
        var readSecond: Int?
        /// When somebody chose the file for this part, in seconds since 1970, or nothing if only its name says it.
        var choice: Int?

        /// The time that counts in a comparison with other files: that of the version that the song has.
        var second: Int { max(lastReadSecond ?? .min, choice ?? .min) }
        /// When the version changed that the song took last, or nothing if the app could read none.
        var lastReadSecond: Int? { isRefused ? readSecond : version.second }

        /// What the app can do with the file.
        var kind: ImportFile.Kind {
            switch part {
            case .band, .drums:
                .audio

            case .score:
                .midi

            case .none:
                .drumMap
            }
        }
    }

    /// What the library took, by the place of the file.
    private(set) var entries: [FilePlace: Entry]
    /// What the drummer decided about files that the app cannot place for sure, and what the library does not have yet.
    public var decisions: [SongChange] = []
    /// Tells whether the library knows which of its drum maps come from the folder.
    ///
    /// An older version of the app did not keep it.
    public var knowsMapSources: Bool = true

    /// The songs whose folder, or one around it, has given the library a drum map at some time.
    public var songsBelowDrumMaps: Set<UUID> {
        entries.filter { place, entry in
            entry.kind == .drumMap && entry.lastReadSecond != nil && !place.folders.isEmpty
        }
        .reduce(into: []) { songs, map in songs.formUnion(self.songs(below: map.key.folders)) }
    }

    /// Creates a memory for a folder that the app has never seen.
    public init() {
        self.init(entries: [:])
    }

    /// Creates a memory of some files.
    init(entries: [FilePlace: Entry]) {
        self.entries = entries
    }

    /// Finds the file that stood at another place before, or returns nothing if it is not clear which one it is.
    private static func index(of entry: Entry, from old: FilePlace, in files: [FolderFile]) -> Int? {
        let namesake: Int? = files.firstIndex { file in
            file.version == entry.version && file.kind == entry.kind && file.place.fileName == old.fileName
        }
        return namesake
            ?? place(of: entry, from: old, in: files).flatMap { place in
                files.firstIndex { file in file.place == place }
            }
    }

    /// Tells whether a file is the other recording of the same export: its name says another part than the old one,
    /// and that of an equal file beside it says the same.
    ///
    /// The app cannot always follow the right one, such as when it stands at the place of a file of another song.
    private static func isTwin(
        _ file: FolderFile,
        of entry: Entry,
        from old: FilePlace,
        in files: [FolderFile]
    ) -> Bool {
        let part: RecordingPart? = PartName(old.name).part
        return PartName(file.place.name).part != part
            && files.contains { other in
                other.version == entry.version && other.kind == entry.kind
                    && other.place.folders == file.place.folders && PartName(other.place.name).part == part
            }
    }

    /// Tells whether a file is a drum map that comes from another folder to the top, where it holds for all songs.
    ///
    /// The library has it only for the songs of the other folder, so it has to take it again.
    private static func holdsForMoreSongs(_ entry: Entry, from old: FilePlace, at new: FilePlace) -> Bool {
        entry.kind == .drumMap && new.folders.isEmpty && !old.folders.isEmpty
    }

    /// Returns the files that a song took, by their places.
    func files(of song: UUID) -> [FilePlace: Entry] { entries.filter { _, entry in entry.song == song } }

    /// Returns the songs that took a file from a folder or from one of the folders in it.
    public func songs(below folders: [String]) -> Set<UUID> {
        let places: [FilePlace: Entry] = entries.filter { place, _ in place.folders.starts(with: folders) }
        return Set(places.values.compactMap(\.song))
    }

    /// Remembers that a song took the files of a change.
    ///
    /// The file that follows a chosen one counts as chosen, too, so that no file comes back that the song left before.
    public mutating func remember(_ change: SongChange, of song: UUID) {
        let earlier: [SongPart: Int] = choices(of: song)
        for (place, entry): (FilePlace, Entry) in files(of: song) {
            let successor: FolderFile? = entry.part.flatMap { part in change.files[part] }
            entries[place]?.isReplaced = entry.isReplaced || successor != nil
        }
        for (part, file): (SongPart, FolderFile) in change.files {
            entries[file.place] = Entry(
                version: file.version,
                part: part,
                song: song,
                choice: change.choices[part] ?? choice(of: file, for: part, in: song) ?? earlier[part]
            )
        }
        for file: FolderFile in change.spares {
            entries[file.place] = Entry(
                version: file.version,
                part: .band,
                song: song,
                isReplaced: true,
                choice: change.choices[.band]
            )
        }
    }

    /// Remembers which files of a change belonged to a song that the drummer has deleted in the meantime.
    ///
    /// What the drummer chose for this song can still become part of another one.
    ///
    /// - Parameters:
    ///   - change: The files that the song does not get any more.
    ///   - song: The song.
    ///   - files: All files in the folder.
    ///   - songs: The other songs of the library.
    public mutating func skip(
        _ change: SongChange,
        of song: UUID,
        in files: [FolderFile],
        for songs: Set<UUID>
    ) {
        let lost: [FilePlace: Entry] = lostEntries(
            of: song,
            to: Array(change.files.values),
            in: files,
            for: songs
        )
        for (part, file): (SongPart, FolderFile) in change.files where change.choices[part] == nil {
            entries[file.place] = lost[file.place] ?? Entry(version: file.version, part: part, song: song)
        }
    }

    /// Remembers which files a song leaves to better ones, so that they go with it if the drummer deletes it.
    ///
    /// A file that the song still uses stays as it is until the better one is in the library. A file that a deleted
    /// song used goes to the song that came back.
    ///
    /// - Parameter plan: The last comparison of the folder with the library.
    public mutating func remember(needlessFilesIn plan: FolderPlan) {
        for (song, offers): (UUID, [FileOffer]) in plan.needless {
            for offer: FileOffer in offers where offer.file.version != .unknown {
                let place: FilePlace = offer.file.place
                if entries[place].map({ entry in entry.isReplaced || entry.song != song }) ?? true {
                    entries[place] = Entry(
                        version: offer.file.version,
                        part: offer.part,
                        song: song,
                        isReplaced: true,
                        choice: offer.choice
                    )
                }
            }
        }
    }

    /// Tells whether the library has taken this version of a file.
    public func hasTaken(_ file: FolderFile) -> Bool {
        let entry: Entry? = entries[file.place]
        return entry?.version == file.version && entry?.isRefused == false
    }

    /// Remembers that the library took a drum map.
    public mutating func remember(drumMap file: FolderFile) {
        entries[file.place] = Entry(version: file.version, part: nil, song: nil)
    }

    /// Remembers that the app cannot read a file of a change, so that it does not try the same file again.
    ///
    /// The other files stay new, so they can still come in, also with a file that has another name.
    ///
    /// - Parameters:
    ///   - change: The change that failed.
    ///   - part: The file that the app cannot read.
    public mutating func refuse(_ change: SongChange, for part: SongPart) {
        if let file: FolderFile = change.files[part] {
            let old: Entry? = entries[file.place]
            let isUsed: Bool = old?.song == change.song && old?.part == part && old?.isReplaced == false
            entries[file.place] = Entry(
                version: file.version,
                part: part,
                song: change.song ?? UUID(),
                isRefused: true,
                readSecond: isUsed ? old?.lastReadSecond : nil,
                choice: change.choices[part]
                    ?? change.song.flatMap { song in choice(of: file, for: part, in: song) }
            )
        }
    }

    /// Remembers that the app cannot read a drum map.
    public mutating func refuse(drumMap file: FolderFile) {
        let readSecond: Int? = entries[file.place]?.lastReadSecond
        entries[file.place] = Entry(
            version: file.version,
            part: nil,
            song: nil,
            isRefused: true,
            readSecond: readSecond
        )
    }

    /// Remembers the versions of the files of a deleted song, so that only a later change brings the song back.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - files: All files in the folder.
    ///   - songs: The other songs of the library.
    public mutating func skip(_ song: UUID, in files: [FolderFile], for songs: Set<UUID>) {
        let own: [FolderFile] = files.filter { file in entries[file.place]?.song == song && !refuses(file) }
        let lost: [FilePlace: Entry] = lostEntries(of: song, to: own, in: files, for: songs)
        for file: FolderFile in own {
            entries[file.place]?.version = file.version
            // The app could not read an earlier version, but it has not tried this one.
            entries[file.place]?.isRefused = false
        }
        entries.merge(lost) { _, open in open }
    }

    /// Leaves a deleted song out in the versions that its files have when the app sees them the next time.
    ///
    /// Until then, the app does not know whether they have changed since it saw them last.
    public mutating func skip(_ song: UUID) {
        for place: FilePlace in files(of: song).keys {
            entries[place]?.version = .unknown
            entries[place]?.isRefused = false
        }
    }

    /// Tells whether the library still has to do what the drummer decided about some files.
    ///
    /// - Parameters:
    ///   - decision: The files with their parts and the song.
    ///   - files: All files in the folder. One that is missing can come back.
    ///   - songs: The songs of the library.
    /// - Returns: False if a song uses one of the files now, the app cannot read one, or the song is gone.
    func isOpen(_ decision: SongChange, in files: [FolderFile], for songs: Set<UUID>) -> Bool {
        guard decision.song.map(songs.contains) ?? true else {
            return false
        }
        let places: Set<FilePlace> = .init(decision.files.values.map(\.place))
        return !files.contains { file in
            places.contains(file.place) && (refuses(file) || isUsed(file.place, by: songs))
        }
    }

    /// Tells whether one of some songs uses a version of a file.
    private func isUsed(_ place: FilePlace, by songs: Set<UUID>) -> Bool {
        guard let entry: Entry = entries[place], !entry.isReplaced, entry.lastReadSecond != nil else {
            return false
        }
        return entry.song.map(songs.contains) ?? false
    }

    /// Tells whether the app could not read this version of a file.
    public func refuses(_ file: FolderFile) -> Bool {
        let entry: Entry? = entries[file.place]
        return entry?.isRefused == true && entry?.version == file.version
    }

    /// Lets all files come in again that belong to no song of the library, such as those of deleted songs, and all that
    /// the app could not read.
    public mutating func forgetFiles(besidesThoseOf songs: Set<UUID>) {
        entries = entries.filter { _, entry in entry.song.map(songs.contains) ?? true }
        for (place, entry): (FilePlace, Entry) in entries where entry.isRefused {
            // The library still has the last good version, so only the damaged one is as good as new.
            entries[place]?.version = .impossible
        }
    }

    /// Finds the files that the drummer has renamed or put into another folder.
    ///
    /// Such a file can have got the name of one that its song no longer uses, or that belonged to a deleted song.
    ///
    /// - Parameters:
    ///   - files: All files in the folder.
    ///   - songs: The songs of the library.
    /// - Returns: The songs around whose files the folders or their drum maps are others now.
    public mutating func follow(_ files: [FolderFile], for songs: Set<UUID>) -> [SongMove] {
        let present: Set<FilePlace> = .init(files.map(\.place))
        let before: [UUID: [FilePlace]] = usedPlaces(among: Set(entries.keys))
        var moved: Set<UUID> = shift(files, for: songs)
        var unknown: [FolderFile] = files.filter { file in
            entries[file.place]?.version != file.version && isFree(file.place, for: songs)
        }
        // The folders into which a drum map has moved.
        var mapFolders: [[String]] = []
        for old: FilePlace in entries.keys.sorted(by: FilePlace.areInOrder) where !present.contains(old) {
            guard let entry: Entry = entries[old], entry.version != .unknown,
                let index: Int = Self.index(of: entry, from: old, in: unknown),
                !Self.isTwin(unknown[index], of: entry, from: old, in: files),
                !Self.holdsForMoreSongs(entry, from: old, at: unknown[index].place)
            else {
                continue
            }
            let new: FilePlace = unknown.remove(at: index).place
            entries[old] = nil
            entries[new] = entry
            if let song: UUID = entry.song {
                moved.insert(song)
            } else if new.folders != old.folders {
                mapFolders.append(new.folders)
            }
        }
        for file: FolderFile in files where entries[file.place]?.version == .unknown {
            // The version was on its way when the drummer deleted the song, or the app had not seen the folder yet.
            entries[file.place]?.version = file.version
        }
        return moves(of: moved, from: before, to: usedPlaces(among: present), besideMapsIn: mapFolders)
    }

    /// Takes note of the files that got the places of each other.
    ///
    /// - Returns: The songs of these files.
    private mutating func shift(_ files: [FolderFile], for songs: Set<UUID>) -> Set<UUID> {
        let before: [FilePlace: Entry] = entries
        let shifts: [FilePlace: FilePlace] = shifts(in: files, for: songs)
        for old: FilePlace in shifts.keys {
            entries[old] = nil
        }
        for (old, new): (FilePlace, FilePlace) in shifts {
            entries[new] = before[old]
        }
        return Set(shifts.keys.compactMap { old in before[old]?.song })
    }
}
