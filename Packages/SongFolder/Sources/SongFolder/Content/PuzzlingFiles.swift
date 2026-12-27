/// MIDI files and recordings in one folder whose names do not say which of them belong together.
public struct PuzzlingFiles: Hashable, Sendable {
    /// The MIDI files.
    public let scores: [FolderFile]
    /// The recordings.
    public let recordings: [FolderFile]

    /// All files.
    var files: [FolderFile] { scores + recordings }

    /// Finds the folders in which both kinds of files wait for a partner.
    ///
    /// - Parameter unplaced: The files that belong to no song.
    /// - Returns: The files of each such folder, in the order of the paths.
    static func all(in unplaced: [FolderFile]) -> [Self] {
        Dictionary(grouping: unplaced, by: \.place.folder)
            .sorted { first, second in first.key < second.key }
            .map { _, files in
                Self(
                    scores: files.filter { file in file.kind == .midi },
                    recordings: files.filter { file in file.kind == .audio }
                )
            }
            .filter { puzzle in !puzzle.scores.isEmpty && !puzzle.recordings.isEmpty }
    }

    /// Puts each MIDI file together with the recordings that can belong to it.
    ///
    /// - Parameter facts: What the app heard in each recording. Without one of them, nothing is sure.
    /// - Returns: The files of each song that shares none with another one.
    public func groups(by facts: [FolderFile: RecordingFacts]) -> [SongGroup] {
        guard recordings.allSatisfy({ recording in facts[recording] != nil }) else {
            return []
        }
        let groups: [SongGroup] = scores.compactMap { score in group(of: score, by: facts) }
        // Two songs with the same length can both lay claim to a recording.
        return groups.filter { group in
            group.recordings.count <= Hearing.mostRecordings
                && groups.allSatisfy { other in
                    other == group || Set(group.recordings).isDisjoint(with: other.recordings)
                }
        }
    }

    /// Finds the songs in the files.
    ///
    /// - Parameters:
    ///   - facts: What the app heard in each recording. Without one of them, nothing is sure.
    ///   - heard: What the recordings of a song have in common, for each group with more than one of them.
    /// - Returns: The songs that leave no doubt.
    public func matches(
        by facts: [FolderFile: RecordingFacts],
        heard: [SongGroup: HeardRecordings]
    ) -> [SongChange] {
        groups(by: facts).compactMap { group in
            let silent: [FolderFile] = group.recordings.filter { file in facts[file]?.scores.isEmpty == true }
            return group.song(silent: silent, heard: heard[group])
        }
    }

    /// Finds the recordings that can belong to a MIDI file, or returns nothing if none surely holds its strokes.
    private func group(of score: FolderFile, by facts: [FolderFile: RecordingFacts]) -> SongGroup? {
        let sounding: [RecordingFacts] = recordings.compactMap { file in facts[file] }
            .filter { known in known.scores.contains(score) }
        guard !sounding.isEmpty, sounding.allSatisfy({ known in known.scores.count == 1 }) else {
            return nil
        }
        let members: [FolderFile] = recordings.filter { file in
            facts[file].map { known in
                known.scores.contains(score)
                    || known.scores.isEmpty && sounding.contains(where: known.isOfSameSong)
            } ?? false
        }
        return SongGroup(score: score, recordings: members)
    }
}
