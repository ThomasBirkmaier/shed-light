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
    /// What the drummer decided and the library does not have yet.
    private(set) var decisions: [SongChange]

    /// What the library took.
    private let memory: FolderMemory
    /// The places of all files in the folder.
    private let present: Set<FilePlace>
    /// The files that songs of the library took, by the song.
    private let taken: [UUID: [FilePlace: FolderMemory.Entry]]
    /// The songs of the library that use a file with a name, by the folder and what the names have in common.
    private let songsWithName: [SongName: Set<UUID>]
    /// The files that the library never took, by the folder and what the names have in common.
    private let newFiles: [SongName: [FolderFile]]

    /// Sorts the files.
    ///
    /// - Parameters:
    ///   - files: All files in the folder.
    ///   - memory: What the library took.
    ///   - songs: The songs of the library.
    ///   - decisions: What the drummer decided, whatever the names of the files say.
    ///   - matches: What the app found by what the files hold.
    init(
        _ files: [FolderFile],
        memory: FolderMemory,
        songs: Set<UUID>,
        decisions: [SongChange],
        matches: [SongChange]
    ) {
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
        self.decisions = decisions.filter { decision in memory.isOpen(decision, in: files, for: songs) }
        let music: [FolderFile] = files.filter { file in file.kind != .drumMap && !memory.refuses(file) }
        let new: [FolderFile] = music.filter { file in memory.entries[file.place] == nil }
        newFiles = .init(grouping: new) { file in SongName(of: file.place) }
        sort(music.sorted(by: FolderFile.isOlder), songs: songs, matches: matches)
    }

    /// Hands each file to its song and then takes the best one for each part.
    private mutating func sort(_ music: [FolderFile], songs: Set<UUID>, matches: [SongChange]) {
        var offers: [UUID: [FileOffer]] = [:]
        let ready: [SongChange] = decisions.compactMap { decision in decision.updated(to: music) }
        follow(ready, with: &offers)
        let decided: Set<FilePlace> = .init(ready.flatMap(\.files.values).map(\.place))
        var others: [FolderFile] = []
        let returning: Set<UUID> = .init(
            music.filter { file in memory.entries[file.place]?.version != file.version }
                .compactMap { file in memory.entries[file.place]?.song }
        )
        for file: FolderFile in music where !decided.contains(file.place) {
            switch owner(of: file, songs: songs, returning: returning) {
            case .deleted:
                waiting.append(WaitingFile(place: file.place, reason: .deleted))

            case .song(let song, let part):
                offers[song, default: []].append(
                    FileOffer(file: file, part: part, choice: memory.choice(of: file, for: part, in: song))
                )

            case .unknown:
                others.append(file)
            }
        }
        follow(matches, among: &others)
        let folders: [String: [FolderFile]] = .init(grouping: others, by: \.place.folder)
        for folder: String in folders.keys.sorted() {
            for (owner, offer): (UUID, FileOffer) in pair(folders[folder] ?? []) {
                offers[owner, default: []].append(offer)
            }
        }
        for (owner, rivals): (UUID, [FileOffer]) in offers {
            choose(among: rivals, for: owner, decided: decided)
        }
        changes.sort { first, second in first.firstPath < second.firstPath }
    }

    /// Hands the files to their songs that the drummer has decided about.
    private mutating func follow(_ decisions: [SongChange], with offers: inout [UUID: [FileOffer]]) {
        for decision: SongChange in decisions {
            if let song: UUID = decision.song {
                offers[song, default: []] += decision.files.map { part, file in
                    FileOffer(file: file, part: part, choice: decision.choices[part])
                }
            } else {
                changes.append(decision)
            }
        }
    }

    /// Makes the new songs that the app found by what the files hold.
    private mutating func follow(_ matches: [SongChange], among others: inout [FolderFile]) {
        for match: SongChange in matches {
            // A file can have arrived on the iPhone since, but a new version can hold something else.
            if let now: SongChange = match.updated(to: others), now.hasVersions(of: match) {
                others.removeAll { file in now.files.values.contains(file) || now.spares.contains(file) }
                waiting += now.spares.map { file in WaitingFile(place: file.place, reason: .surplus) }
                changes.append(now)
            }
        }
    }

    /// Finds out where a file belongs, first by what the library took and then by its name.
    ///
    /// - Parameters:
    ///   - file: The file.
    ///   - songs: The songs of the library.
    ///   - returning: The songs that come back if they are deleted, because one of their files has changed.
    /// - Returns: The song with the part that the file holds, if it belongs to one of the library.
    private func owner(
        of file: FolderFile,
        songs: Set<UUID>,
        returning: Set<UUID>
    ) -> Owner {
        let entry: FolderMemory.Entry? = memory.entries[file.place]
        let named: UUID? = song(named: file)
        // The name of a file that its song no longer uses can belong to another song by now.
        let isFree: Bool = entry?.isReplaced == true && named != nil && named != entry?.song
        if !isFree, let entry: FolderMemory.Entry, let song: UUID = entry.song {
            if songs.contains(song), let part: SongPart = entry.part {
                let isOpen: Bool = entry.isReplaced || entry.version != file.version
                return isStray(file) || memory.isOfNextSong(file, after: song)
                    ? .unknown
                    : .song(song, (isOpen ? memory.namedPart(of: file, in: song) : nil) ?? part)
            }
            if !returning.contains(song) {
                return .deleted
            }
        }
        let left: UUID? = isStray(file) ? nil : memory.song(thatLeft: file, among: songs)
        return (named ?? left)
            .map { song in .song(song, memory.namedPart(of: file, in: song) ?? .band) } ?? .unknown
    }

    /// Tells whether a song does not use this version of a file for a part.
    private func isNew(_ offer: FileOffer, for song: UUID) -> Bool {
        let entry: FolderMemory.Entry? = taken[song]?[offer.file.place]
        return entry?.version != offer.file.version || entry?.isReplaced == true || entry?.part != offer.part
    }

    /// Tells whether a file that its song no longer uses can make a song of its own with a new file of the same name.
    ///
    /// The first file of the next song can come into a song by mistake.
    private func isStray(_ file: FolderFile) -> Bool {
        let name: SongName = .init(of: file.place)
        guard memory.entries[file.place]?.isReplaced != false, songsWithName[name] == nil else {
            return false
        }
        return newFiles[name]?.contains { other in other.kind != file.kind } == true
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
        let songs: [SongFiles] = FolderFile.groups(of: files)
            .flatMap { group in ImportPairing(group.map(\.importFile)).songs }
            .filter { song in song.audio != nil || song.drums != nil }
        var used: Set<FilePlace> = []
        for song: SongFiles in songs {
            let urls: [SongPart: URL] = [.band: song.audio, .drums: song.drums, .score: song.midi]
                .compactMapValues(\.self)
            // Next to "Playback", a recording with only the name of the song can hold everything.
            let parts: [SongPart: FolderFile] = urls.compactMapValues { url in byURL[url] }
                .filter { part, file in part != .drums || file.namedPart == .drums }
            used.formUnion(parts.values.map(\.place))
            changes.append(
                SongChange(
                    song: nil,
                    name: song.name,
                    album: files.first?.place.album,
                    files: parts,
                    choices: [:],
                    spares: []
                )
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
                waiting.append(WaitingFile(place: file.place, reason: file.lack))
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
        return (song, FileOffer(file: file, part: part, choice: nil))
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

    /// Finds the best file for a part of a song, or nothing if the song took a better one that is no longer there.
    ///
    /// The names decide first. But if somebody chose a file whose name does not say the part, only newer ones count.
    /// As long as the list lacks the file that the song uses, no file comes back that the song left for it.
    ///
    /// - Parameters:
    ///   - rivals: The files that can hold the part.
    ///   - used: The files that the song took for the part and that are no choice now.
    ///   - song: The song.
    /// - Returns: The file that the song uses or has to take.
    private func best(
        of rivals: [FileOffer],
        besides used: [FilePlace: FolderMemory.Entry],
        for song: UUID
    ) -> FileOffer? {
        let last: Int = used.values.map(\.second).max() ?? .min
        let choices: [FileOffer] = rivals.filter { offer in
            !isNew(offer, for: song)
                || offer.second > last
                    && (used.isEmpty || !memory.hasLeft(offer.file, for: offer.part, in: song))
        }
        let chosen: FileOffer? = choices.filter(\.isFreeChoice).max(by: FileOffer.isOlder)
        let newer: [FileOffer] = choices.filter { offer in
            chosen.map { other in FileOffer.isOlder(other, than: offer) } ?? true
        }
        return newer.max(by: FileOffer.isWeaker) ?? chosen
    }

    /// Takes the best file for each part of a song, if the song does not have it yet.
    ///
    /// - Parameters:
    ///   - offers: The files that can hold a part of the song.
    ///   - song: The song.
    ///   - decided: The files that the drummer chose just now, which count more than all others.
    private mutating func choose(among offers: [FileOffer], for song: UUID, decided: Set<FilePlace>) {
        var new: [SongPart: FileOffer] = [:]
        for (part, rivals): (SongPart, [FileOffer]) in Dictionary(grouping: offers, by: \.part) {
            let used: [FilePlace: FolderMemory.Entry] = usedFiles(
                for: part,
                of: song,
                besides: Set(rivals.map(\.file.place))
            )
            let best: FileOffer? =
                rivals.first { offer in decided.contains(offer.file.place) }
                ?? best(
                    of: rivals.filter { offer in !memory.isOutdone(offer.file, for: part, in: song) },
                    besides: used,
                    for: song
                )
            let isUsedGone: Bool = best == nil && !used.keys.contains(where: present.contains)
            let others: [FileOffer] = rivals.filter { offer in offer.file != best?.file }
            waiting += others.map { offer in
                WaitingFile(place: offer.file.place, reason: isUsedGone ? .older : .surplus)
            }
            if best?.file.isHere != false {
                // As long as the best file is on its way, the song can still need another one.
                needless[song, default: []] += others
            }
            if let best: FileOffer, isNew(best, for: song) {
                new[part] = best
            }
        }
        if let file: FolderFile = new.values.map(\.file).min(by: FolderFile.isOlder) {
            changes.append(
                SongChange(
                    song: song,
                    name: file.importFile.songTitle,
                    album: file.place.album,
                    files: new.mapValues(\.file),
                    choices: new.compactMapValues(\.choice),
                    spares: []
                )
            )
        }
    }
}
