import struct Foundation.UUID

/// Finds the most likely song of each file that the app cannot place for sure, for the drummer to agree to.
public struct SuggestionFinder: Sendable {
    /// The likeness from which two names can mean the same song.
    private static let clearLikeness: Double = 0.5

    /// The songs of the library.
    private let songs: [KnownSong]
    /// What the app heard in the recordings.
    private let facts: [FolderFile: RecordingFacts]

    /// Gets ready for some files.
    ///
    /// - Parameters:
    ///   - songs: The songs of the library.
    ///   - facts: What the app heard in the recordings, as far as it has listened to them.
    public init(songs: [KnownSong], facts: [FolderFile: RecordingFacts]) {
        self.songs = songs
        self.facts = facts
    }

    /// Returns how alike two names are, or 0 if they hardly mean the same song.
    private static func likeness(of first: String, and second: String) -> Double {
        let likeness: Double = Likeness.between(PartName(first).song, and: PartName(second).song)
        return likeness < clearLikeness ? 0 : likeness
    }

    /// Takes the guesses with the most evidence that leave no doubt about their files.
    private static func clearest(of guesses: [Guess]) -> [SongChange] {
        var open: [Guess] = guesses.filter { guess in guess.evidence > 0 }
            .sorted { first, second in first.evidence > second.evidence }
        var changes: [SongChange] = []
        while let best: Guess = open.first {
            let rivals: [Guess] = open.dropFirst()
                .filter { other in other.evidence == best.evidence && other.excludes(best) }
            if rivals.isEmpty {
                changes.append(best.change)
                open.removeAll { other in other.excludes(best) }
            } else {
                // A weaker guess about one of these files would only mislead.
                open.removeAll { other in ([best] + rivals).contains(where: other.sharesFile) }
            }
        }
        return changes
    }

    /// Puts the files of the same song together.
    private static func merged(_ changes: [SongChange]) -> [SongChange] {
        var files: [UUID: [SongPart: FolderFile]] = [:]
        for change: SongChange in changes {
            if let song: UUID = change.song {
                files[song, default: [:]].merge(change.files) { first, _ in first }
            }
        }
        return changes.filter { change in change.song == nil }
            + files.map { song, files in SongChange(files, for: song) }
    }

    /// Finds the most likely songs.
    ///
    /// - Parameter files: The files that belong to no song.
    /// - Returns: What the library takes if the drummer agrees, in the order of the paths. A file without a likely song
    ///   is in none of these changes.
    public func suggestions(for files: [FolderFile]) -> [SongChange] {
        let folders: [String: [FolderFile]] = .init(grouping: files, by: \.place.folder)
        let guesses: [Guess] = files.flatMap(guessesOfKnownSongs) + folders.values.flatMap(guessesOfNewSongs)
        return Self.merged(Self.clearest(of: guesses))
            .sorted { first, second in first.firstPath < second.firstPath }
    }

    /// Compares a file with each song of the library.
    private func guessesOfKnownSongs(for file: FolderFile) -> [Guess] {
        let part: SongPart = file.likelyPart
        let known: RecordingFacts? = facts[file]
        return songs.map { song in
            let likenesses: [Double] = song.names.map { name in
                Self.likeness(of: name, and: file.place.name)
            }
            let isAsLong: Bool = song.duration.flatMap { duration in known?.isAsLong(as: duration) } == true
            let hasTitle: Bool = known?.title.map(song.names.contains) == true
            // Beside the drums alone, the drums of a recording of everything, which is as long, would sound twice.
            let saysPart: Bool = !song.hasDrums || file.namedPart != nil
            return Guess(
                change: SongChange([part: file], for: song.id),
                evidence: (likenesses.max() ?? 0) + (isAsLong && saysPart ? 1 : 0)
                    + (hasTitle && saysPart ? 1 : 0)
            )
        }
    }

    /// Compares each MIDI file in a folder with the recordings beside it.
    private func guessesOfNewSongs(in files: [FolderFile]) -> [Guess] {
        let scores: [FolderFile] = files.filter { file in file.kind == .midi }
        let groups: [[FolderFile]] = recordingsOfSameSong(in: files)
        return scores.flatMap { score in
            groups.compactMap { recordings in
                var parts: [SongPart: FolderFile] = parts(of: recordings)
                guard !parts.isEmpty else {
                    return nil
                }
                parts[.score] = score
                let likenesses: [Double] = recordings.map { recording in
                    Self.likeness(of: score.place.name, and: recording.place.name)
                }
                let sounds: Bool = recordings.contains { file in facts[file]?.scores.contains(score) == true }
                // Files that are alone in a folder hardly come from two songs.
                let isAlone: Bool = scores.count == 1 && groups.count == 1
                return Guess(
                    change: SongChange(parts, for: nil),
                    evidence: (likenesses.max() ?? 0) + (sounds ? 1 : 0) + (isAlone ? Self.clearLikeness : 0)
                )
            }
        }
    }

    /// Puts the recordings together that come from the same song, by their names or by their length and their title.
    private func recordingsOfSameSong(in files: [FolderFile]) -> [[FolderFile]] {
        files.filter { file in file.kind == .audio }
            .reduce(into: []) { groups, file in
                let index: Int? = groups.firstIndex { group in
                    group.contains { other in areOfSameSong(file, other) }
                }
                if let index: Int {
                    groups[index].append(file)
                } else {
                    groups.append([file])
                }
            }
    }

    /// Tells whether two recordings can come from the same song.
    private func areOfSameSong(_ first: FolderFile, _ second: FolderFile) -> Bool {
        if let known: RecordingFacts = facts[first], let other: RecordingFacts = facts[second] {
            return known.isOfSameSong(as: other)
        }
        return PartName.areOfSameSong(first.place.name, second.place.name)
    }

    /// Finds out which recording holds the band and which one the drums, or returns nothing if that is not clear.
    private func parts(of recordings: [FolderFile]) -> [SongPart: FolderFile] {
        let sounding: [FolderFile] = recordings.filter { file in facts[file]?.scores.isEmpty == false }
        let silent: [FolderFile] = recordings.filter { file in facts[file]?.scores.isEmpty == true }
        if sounding.count == 1, silent.count == 1, recordings.allSatisfy({ file in file.namedPart == nil }) {
            return [.band: silent, .drums: sounding].compactMapValues(\.first)
        }
        let pair: RecordingPair = .init(recordings.map(\.importFile))
        let parts: [SongPart: FolderFile] = [.band: pair.band, .drums: pair.drums]
            .compactMapValues { recording in recordings.first { file in file.importFile == recording } }
        guard let drums: FolderFile = parts[.drums], drums.namedPart != .drums else {
            return parts
        }
        // The order of the files says nothing about the drums.
        return parts.filter { _, file in file.namedPart == .band }
    }
}
