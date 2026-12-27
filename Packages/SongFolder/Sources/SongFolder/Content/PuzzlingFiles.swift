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
    /// - Parameters:
    ///   - waiting: The files that are not in the library.
    ///   - files: All files in the folder of the app.
    /// - Returns: The files of each such folder, in the order of the paths.
    static func all(in waiting: [WaitingFile], of files: [FolderFile]) -> [Self] {
        let places: Set<FilePlace> = .init(
            waiting.filter { file in file.reason == .noRecording || file.reason == .noScore }.map(\.place)
        )
        let alone: [FolderFile] = files.filter { file in places.contains(file.place) }
        return Dictionary(grouping: alone, by: \.place.folder)
            .sorted { first, second in first.key < second.key }
            .map { _, unsorted in
                let sorted: [FolderFile] = unsorted.sorted { first, second in
                    FilePlace.areInOrder(first.place, second.place)
                }
                return Self(
                    scores: sorted.filter { file in file.kind == .midi },
                    recordings: sorted.filter { file in file.kind == .audio }
                )
            }
            .filter { puzzle in !puzzle.scores.isEmpty && !puzzle.recordings.isEmpty }
    }

    /// Finds the songs in the files.
    ///
    /// - Parameter facts: What the app heard in each recording. Without one of them, nothing is sure.
    /// - Returns: The songs that leave no doubt.
    public func matches(by facts: [FolderFile: RecordingFacts]) -> [SongChange] {
        guard recordings.allSatisfy({ recording in facts[recording] != nil }) else {
            return []
        }
        let claims: [SongChange] = scores.compactMap { score in match(for: score, by: facts) }
        // Two songs with the same length can both lay claim to a recording.
        return claims.filter { match in
            claims.allSatisfy { other in
                other == match || Set(match.files.values).isDisjoint(with: other.files.values)
            }
        }
    }

    /// Finds the recordings of a MIDI file, or returns nothing if they are not clear.
    private func match(for score: FolderFile, by facts: [FolderFile: RecordingFacts]) -> SongChange? {
        let sounding: [FolderFile] = recordings.filter { file in facts[file]?.scores.contains(score) == true }
        // The strokes sound in a recording of everything too, so the name tells these two apart.
        let named: [FolderFile] = sounding.filter { file in file.namedPart == .drums }
        let candidates: [FolderFile] = named.isEmpty ? sounding : named
        guard candidates.count == 1, let recording: FolderFile = candidates.first,
            let known: RecordingFacts = facts[recording], known.scores.count == 1
        else {
            return nil
        }
        let others: [FolderFile] = recordings.filter { file in
            file != recording && facts[file]?.isOfSameSong(as: known) == true
        }
        let silent: [FolderFile] = others.filter { file in facts[file]?.scores.isEmpty == true }
        let bands: [FolderFile] = silent.isEmpty ? others.filter(sounding.contains) : silent
        guard let band: FolderFile = bands.first else {
            return SongChange(newSongOf: [.score: score, recording.namedPart ?? .band: recording])
        }
        return bands.count == 1
            ? SongChange(newSongOf: [.score: score, .band: band, .drums: recording]) : nil
    }
}
