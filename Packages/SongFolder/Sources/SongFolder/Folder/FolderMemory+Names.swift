public import struct Foundation.UUID

/// Tells what the name of a file says after somebody has chosen files for a song.
extension FolderMemory {
    /// Finds the files of a song that have another name now than the library knows.
    ///
    /// The drummer can have renamed such a file, or replaced it in the library by one from elsewhere. Only the content
    /// of the files tells which of the two it was.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - names: The names that the library knows.
    ///   - files: All files in the folder.
    /// - Returns: The files in the version that the song took, by what they are for the song.
    public func filesWithOtherNames(
        of song: UUID,
        than names: FileNames,
        in files: [FolderFile]
    ) -> [SongPart: FolderFile] {
        files.reduce(into: [:]) { others, file in
            guard let entry: Entry = entries[file.place], let part: SongPart = entry.part, entry.song == song,
                !entry.isReplaced, !entry.isRefused, entry.version == file.version
            else {
                return
            }
            if names.byPart[part] != file.place.fileName {
                others[part] = file
            }
        }
    }

    /// Returns the part of a song that the name of a file says, or nothing if it says none.
    ///
    /// If somebody chose a file with this name for a part, the name says this part from then on. In an export with one
    /// name for everything, the name of the recording says nothing, unless another recording holds the song.
    func namedPart(of file: FolderFile, in song: UUID) -> SongPart? {
        let namesakes: [Entry] = namesakes(of: file, in: song)
        let chosen: Entry? = namesakes.filter { entry in entry.choice != nil && entry.kind == file.kind }
            .max { first, second in first.choice ?? .min < second.choice ?? .min }
        if let part: SongPart = chosen?.part {
            return part
        }
        let hasOtherBand: Bool = files(of: song).contains { place, entry in
            entry.part == .band && !entry.isReplaced && !place.isNamesake(of: file.place)
        }
        let hasNameOfScore: Bool = namesakes.contains { entry in entry.part == .score }
        return hasNameOfScore && !hasOtherBand && file.kind == .audio ? nil : file.namedPart
    }

    /// Returns when somebody chose the files that a song uses, for the parts for which that happened.
    func choices(of song: UUID) -> [SongPart: Int] {
        files(of: song).values.filter { entry in !entry.isReplaced && entry.lastReadSecond != nil }
            .reduce(into: [:]) { choices, entry in
                if let part: SongPart = entry.part, let choice: Int = entry.choice {
                    choices[part] = max(choice, choices[part] ?? .min)
                }
            }
    }

    /// Returns when somebody chose a file for a part of a song, or nothing if only its name says the part.
    ///
    /// A later export in another format goes on with the choice.
    func choice(of file: FolderFile, for part: SongPart, in song: UUID) -> Int? {
        let entry: Entry? = entries[file.place]
        let own: Int? = entry?.part == part && entry?.song == song ? entry?.choice : nil
        let inherited: Int? = namesakes(of: file, in: song)
            .compactMap { entry in entry.part == part ? entry.choice : nil }
            .filter { second in second < file.version.second }
            .max()
        return own ?? inherited
    }

    /// Tells whether a song left a file because somebody chose another one for its part.
    ///
    /// A music program exports all files of a song again, in any order. So a new version of such a file says nothing.
    /// The version that the song left stays out in any case: its time can be later than that of the choice only because
    /// the clock of the computer was wrong.
    func isOutdone(_ file: FolderFile, for part: SongPart, in song: UUID) -> Bool {
        let chosen: [FilePlace] = files(of: song)
            .filter { _, entry in entry.part == part && entry.choice != nil && !entry.isReplaced }
            .filter { _, entry in entry.lastReadSecond != nil }
            .map(\.key)
        let isLeftForChoice: Bool = !chosen.contains(where: file.place.isNamesake) && isLeft(file, in: song)
        return !chosen.isEmpty && (isLeftForChoice || hasLeft(file, for: part, in: song))
    }

    /// Tells whether a song left exactly this version of a file for another one that counts more for this part.
    func hasLeft(_ file: FolderFile, for part: SongPart, in song: UUID) -> Bool {
        guard let entry: Entry = entries[file.place], entry.song == song, entry.part == part else {
            return false
        }
        return entry.isReplaced && entry.version == file.version
    }

    /// Tells whether a file that a song left has new content under another name than the files that the song uses.
    ///
    /// It most likely is the first file of the next song. A file that somebody chose for the song stays with it, as
    /// does one that has to give way to a chosen file.
    func isOfNextSong(_ file: FolderFile, after song: UUID) -> Bool {
        guard let entry: Entry = entries[file.place], let part: SongPart = entry.part, entry.song == song,
            entry.isReplaced, entry.choice == nil, entry.version != file.version, !file.place.namesOnlyPart
        else {
            return false
        }
        let name: SongName = .init(of: file.place)
        let hasNameOfSong: Bool = files(of: song).contains { place, used in
            !used.isReplaced && SongName(of: place) == name
        }
        return !hasNameOfSong && !isOutdone(file, for: part, in: song)
    }

    /// Finds the only song that had a file with this name for another format and left it for another file.
    func song(thatLeft file: FolderFile, among songs: Set<UUID>) -> UUID? {
        let owners: [UUID] = songs.filter { song in isLeft(file, in: song) }
        return owners.count == 1 ? owners.first : nil
    }

    /// Tells whether a song left a file for another one, also if it now comes in another format.
    private func isLeft(_ file: FolderFile, in song: UUID) -> Bool {
        if let entry: Entry = entries[file.place], entry.song == song {
            return entry.isReplaced
        }
        let earlier: [Entry] = namesakes(of: file, in: song).filter { entry in entry.kind == file.kind }
        return !earlier.isEmpty && earlier.allSatisfy(\.isReplaced)
    }

    /// Finds what a song took from files in the same folder with exactly the same name.
    private func namesakes(of file: FolderFile, in song: UUID) -> [Entry] {
        entries.filter { place, entry in entry.song == song && place.isNamesake(of: file.place) }
            .map(\.value)
    }
}
