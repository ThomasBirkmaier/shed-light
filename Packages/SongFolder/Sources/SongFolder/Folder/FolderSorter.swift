import struct Foundation.URL
import struct Foundation.UUID

/// Finds out which new files in the folder belong to which song.
struct FolderSorter {
    /// Where a file belongs.
    private enum Owner {
        /// To a song that the drummer has deleted.
        case deleted
        /// To a song of the library, as one of its parts.
        case song(UUID, SongPart)
        /// To no song that the library knows.
        case unknown
    }

    /// The new files of each song.
    private(set) var changes: [SongChange] = []
    /// The files that belong to no song, or that another file of their song makes needless.
    private(set) var waiting: [WaitingFile] = []
    /// The files that a song does not need because it uses a better one, by the song.
    private(set) var needless: [UUID: [FileOffer]] = [:]

    /// What the library took.
    private let memory: FolderMemory
    /// The places of all files in the folder.
    private let present: Set<FilePlace>
    /// The files that songs of the library took, by the song.
    private let taken: [UUID: [FilePlace: FolderMemory.Entry]]
    /// The songs of the library that use a file with a name, by the folder and what the names have in common.
    private let songsWithName: [SongName: Set<UUID>]

    /// Sorts the files.
    ///
    /// - Parameters:
    ///   - files: All files in the folder.
    ///   - memory: What the library took.
    ///   - songs: The songs of the library.
    ///   - matches: The songs that the app found by what their files hold.
    init(_ files: [FolderFile], memory: FolderMemory, songs: Set<UUID>, matches: [SongChange]) {
        self.memory = memory
        present = Set(files.map(\.place))
        var entries: [UUID: [FilePlace: FolderMemory.Entry]] = [:]
        var names: [SongName: Set<UUID>] = [:]
        for (place, entry): (FilePlace, FolderMemory.Entry) in memory.entries {
            // A file that the app could never read has not become part of the song.
            if let song: UUID = entry.song, songs.contains(song), entry.lastReadSecond != nil {
                entries[song, default: [:]][place] = entry
                // The name of a file that the song no longer uses can belong to another song.
                if !entry.isReplaced {
                    names[SongName(of: place), default: []].insert(song)
                }
            }
        }
        taken = entries
        songsWithName = names
        let music: [FolderFile] = files.filter { file in file.kind != .drumMap && !memory.refuses(file) }
        sort(music.sorted(by: FolderFile.isOlder), songs: songs, matches: matches)
    }

    /// Splits the files of a folder into those that belong together by their names.
    ///
    /// Files come one after the other. So a file that is alone with one of another name can just as well be the first
    /// one of the next song. A name that says only the part, such as "Drums", fits any song, but only if there is no
    /// other one to choose.
    private static func groups(of files: [FolderFile]) -> [[FolderFile]] {
        let named: [SongName: [FolderFile]] = .init(
            grouping: files.filter { file in !file.place.namesOnlyPart }
        ) { file in SongName(of: file.place) }
        return named.count > 1 ? named.values + [files.filter(\.place.namesOnlyPart)] : [files]
    }

    /// Hands each file to its song and then takes the best one for each part.
    private mutating func sort(_ music: [FolderFile], songs: Set<UUID>, matches: [SongChange]) {
        var offers: [UUID: [FileOffer]] = [:]
        var others: [FolderFile] = []
        let returning: Set<UUID> = .init(
            music.filter { file in memory.entries[file.place]?.version != file.version }
                .compactMap { file in memory.entries[file.place]?.song }
        )
        for file: FolderFile in music {
            switch owner(of: file, among: music, songs: songs, returning: returning) {
            case .deleted:
                waiting.append(WaitingFile(place: file.place, reason: .deleted))

            case .song(let song, let part):
                offers[song, default: []].append(FileOffer(file: file, part: part))

            case .unknown:
                others.append(file)
            }
        }
        for match: SongChange in matches where match.files.values.allSatisfy(others.contains) {
            others.removeAll(where: match.files.values.contains)
            changes.append(match)
        }
        let folders: [String: [FolderFile]] = .init(grouping: others, by: \.place.folder)
        for folder: String in folders.keys.sorted() {
            for (owner, offer): (UUID, FileOffer) in pair(folders[folder] ?? []) {
                offers[owner, default: []].append(offer)
            }
        }
        for (owner, rivals): (UUID, [FileOffer]) in offers {
            choose(among: rivals, for: owner)
        }
        changes.sort { first, second in first.firstPath < second.firstPath }
    }

    /// Finds out where a file belongs, first by what the library took and then by its name.
    ///
    /// - Parameters:
    ///   - file: The file.
    ///   - music: All files that can belong to a song.
    ///   - songs: The songs of the library.
    ///   - returning: The songs that come back if they are deleted, because one of their files has changed.
    /// - Returns: The song with the part that the file holds, if it belongs to one of the library.
    private func owner(
        of file: FolderFile,
        among music: [FolderFile],
        songs: Set<UUID>,
        returning: Set<UUID>
    ) -> Owner {
        if let entry: FolderMemory.Entry = memory.entries[file.place], let song: UUID = entry.song {
            if songs.contains(song), let part: SongPart = entry.part {
                let isOpen: Bool = entry.isReplaced || entry.version != file.version
                return isStray(file, among: music)
                    ? .unknown
                    : .song(song, (isOpen ? namedPart(of: file, in: song) : nil) ?? part)
            }
            if !returning.contains(song) {
                return .deleted
            }
        }
        return song(named: file)
            .map { song in .song(song, namedPart(of: file, in: song) ?? .band) } ?? .unknown
    }

    /// Tells whether the song of a file does not use this version of it for a part.
    private func isNew(_ offer: FileOffer) -> Bool {
        let entry: FolderMemory.Entry? = memory.entries[offer.file.place]
        return entry?.version != offer.file.version || entry?.isReplaced == true || entry?.part != offer.part
    }

    /// Tells whether a file that its song no longer uses can make a song of its own with a new file of the same name.
    ///
    /// The first file of the next song can come into a song by mistake.
    private func isStray(_ file: FolderFile, among music: [FolderFile]) -> Bool {
        let name: SongName = .init(of: file.place)
        guard memory.entries[file.place]?.isReplaced == true, songsWithName[name] == nil else {
            return false
        }
        return music.contains { other in
            other.kind != file.kind && SongName(of: other.place) == name && memory.entries[other.place] == nil
        }
    }

    /// Returns the part of a song that the name of a file says, or nothing if it says none.
    ///
    /// In an export with one name for everything, the name of the recording says nothing.
    private func namedPart(of file: FolderFile, in song: UUID) -> SongPart? {
        let name: String = file.place.name.lowercased()
        let hasNameOfScore: Bool = taken[song, default: [:]].contains { place, entry in
            entry.part == .score && place.name.lowercased() == name
        }
        return hasNameOfScore && file.kind == .audio ? nil : file.namedPart
    }

    /// Finds the song that uses files in the same folder with the same name, unless there are more such songs.
    private func song(named file: FolderFile) -> UUID? {
        let songs: Set<UUID> = songsWithName[SongName(of: file.place)] ?? []
        return songs.count == 1 ? songs.first : nil
    }

    /// Makes new songs of the files in one folder.
    ///
    /// - Returns: The files that belong to a song of the library although their names say only the part.
    private mutating func pair(_ files: [FolderFile]) -> [(UUID, FileOffer)] {
        let byURL: [URL: FolderFile] = .init(uniqueKeysWithValues: files.map { file in (file.url, file) })
        let songs: [SongFiles] = Self.groups(of: files)
            .flatMap { group in ImportPairing(group.map(\.importFile)).songs }
            .filter { song in song.audio != nil || song.drums != nil }
        var used: Set<FilePlace> = []
        for song: SongFiles in songs {
            let urls: [SongPart: URL] = [.band: song.audio, .drums: song.drums, .score: song.midi]
                .compactMapValues(\.self)
            let parts: [SongPart: FolderFile] = urls.compactMapValues { url in byURL[url] }
            used.formUnion(parts.values.map(\.place))
            changes.append(
                SongChange(song: nil, name: song.name, album: files.first?.place.album, files: parts)
            )
        }
        let usedNames: Set<SongName> = .init(used.map(SongName.init))
        let isOnlyPart: Bool = files.allSatisfy(\.place.namesOnlyPart)
        var additions: [(UUID, FileOffer)] = []
        for file: FolderFile in files where !used.contains(file.place) {
            if isOnlyPart, let addition: (UUID, FileOffer) = addition(of: file) {
                additions.append(addition)
            } else if usedNames.contains(SongName(of: file.place)) {
                waiting.append(WaitingFile(place: file.place, reason: .surplus))
            } else {
                waiting.append(
                    WaitingFile(place: file.place, reason: file.kind == .midi ? .noRecording : .noScore)
                )
            }
        }
        return additions
    }

    /// Finds the only song of a folder, if it has no file yet for the part that the name of a file says.
    private func addition(of file: FolderFile) -> (UUID, FileOffer)? {
        let songs: [UUID] = taken.filter { _, entries in
            entries.contains { place, entry in place.folder == file.place.folder && !entry.isReplaced }
        }
        .map(\.key)
        guard songs.count == 1, let song: UUID = songs.first, let part: SongPart = file.namedPart,
            let entries: [FilePlace: FolderMemory.Entry] = taken[song],
            entries.keys.contains(where: present.contains),
            !entries.values.contains(where: { entry in entry.part == part })
        else {
            return nil
        }
        return (song, FileOffer(file: file, part: part))
    }

    /// Finds the files that a song took for a part and that are no choice now, except those that another one replaced.
    ///
    /// Such a file is missing in the list, or the app cannot read its last version. It still counts, so that the song
    /// never falls back to an older file.
    private func usedFiles(
        for part: SongPart,
        of song: UUID,
        besides choices: Set<FilePlace>
    ) -> [FilePlace: FolderMemory.Entry] {
        taken[song, default: [:]].filter { place, entry in
            entry.part == part && !entry.isReplaced && !choices.contains(place)
        }
    }

    /// Takes the best file for each part of a song, if the song does not have it yet.
    private mutating func choose(among offers: [FileOffer], for song: UUID) {
        var new: [SongPart: FolderFile] = [:]
        for (part, rivals): (SongPart, [FileOffer]) in Dictionary(grouping: offers, by: \.part) {
            let used: [FilePlace: FolderMemory.Entry] = usedFiles(
                for: part,
                of: song,
                besides: Set(rivals.map(\.file.place))
            )
            let last: Int = used.values.compactMap(\.lastReadSecond).max() ?? .min
            let choices: [FileOffer] = rivals.filter { offer in
                !isNew(offer) || offer.file.version.second > last
            }
            let best: FileOffer? = choices.max { first, second in FileOffer.isWeaker(first, than: second) }
            let isUsedGone: Bool = best == nil && !used.keys.contains(where: present.contains)
            for offer: FileOffer in rivals where offer.file != best?.file {
                waiting.append(WaitingFile(place: offer.file.place, reason: isUsedGone ? .older : .surplus))
                needless[song, default: []].append(offer)
            }
            if let best: FileOffer, isNew(best) {
                new[part] = best.file
            }
        }
        if let file: FolderFile = new.values.min(by: FolderFile.isOlder) {
            changes.append(
                SongChange(song: song, name: file.importFile.songTitle, album: file.place.album, files: new)
            )
        }
    }
}
