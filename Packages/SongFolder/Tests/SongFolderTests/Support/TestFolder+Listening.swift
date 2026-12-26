import Testing

import struct Foundation.URL

@testable import SongFolder

/// Lets the app listen to the recordings in the folder.
extension TestFolder {
    /// Compares the recordings of a song, which the app reads at other places.
    private static func compare(_ group: SongGroup, in sounds: [String: Sound]) throws -> HeardRecordings {
        let copies: [URL] = group.files.indices.map { index in URL(filePath: "/copies/\(index)") }
        let places: [String: URL] = .init(
            uniqueKeysWithValues: zip(group.files, copies).map { file, copy in (file.place.path, copy) }
        )
        var facts: [URL: HeardRecordings.Fact] = [:]
        var pairs: Set<HeardRecordings.Pair> = []
        for file: FolderFile in group.recordings {
            let copy: URL = try #require(places[file.place.path])
            let sound: Sound = try #require(sounds[file.place.path])
            let hasStrokes: Bool = (sound.scores + sound.doubtfulScores).contains(group.score.place.path)
            facts[copy] = .init(strokesStart: hasStrokes ? 0 : nil, duration: sound.duration)
            pairs.formUnion(
                sound.parts.compactMap { path in places[path] }
                    .map { part in HeardRecordings.Pair(whole: copy, part: part) }
            )
        }
        let question: SoundQuestion = try #require(group.question(about: copies))
        return group.original(of: HeardRecordings(question, facts: facts, pairs: pairs), in: copies)
    }

    /// Finds the songs in the folder, which has one puzzle, by the sound of its recordings.
    ///
    /// - Parameter sounds: What the app hears by the path of the recording.
    /// - Returns: The plan with these songs.
    /// - Throws: An error if the folder has no puzzle.
    @discardableResult
    mutating func listen(to sounds: [String: Sound]) throws -> FolderPlan {
        let puzzle: PuzzlingFiles = try #require(plan.puzzles.first)
        var facts: [FolderFile: RecordingFacts] = [:]
        for file: FolderFile in puzzle.recordings {
            facts[file] = sounds[file.place.path].map { sound in
                RecordingFacts(
                    duration: sound.duration,
                    title: sound.title,
                    scores: Set(puzzle.scores.filter { score in sound.scores.contains(score.place.path) })
                )
            }
        }
        var heard: [SongGroup: HeardRecordings] = [:]
        for group: SongGroup in puzzle.groups(by: facts) where group.recordings.count > 1 {
            heard[group] = try Self.compare(group, in: sounds)
        }
        matches = puzzle.matches(by: facts, heard: heard)
        return plan
    }
}
