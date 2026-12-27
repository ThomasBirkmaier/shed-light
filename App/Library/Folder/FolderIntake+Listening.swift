import Foundation
import PracticeCore
import SongFolder

/// Finds out which files belong together if their names do not say it.
extension FolderIntake {
    /// Tells in which MIDI files the app finds the strokes that sound in a recording.
    ///
    /// - Parameters:
    ///   - comparison: The recording and the MIDI files.
    ///   - copies: The places of these files, that of the recording first.
    ///   - drumMap: The drum of each key.
    /// - Returns: What the app heard. A file that it cannot read has nothing in common with the others.
    private static func listen(
        to comparison: Comparison,
        in copies: [URL],
        drumMap: DrumMap
    ) async -> RecordingFacts {
        guard let recording: URL = copies.first,
            let analysis: RecordingAnalysis = try? await RecordingAnalysis.listen(to: recording).analysis
        else {
            return RecordingFacts(duration: 0, title: nil, scores: [])
        }
        var sounding: Set<FolderFile> = []
        for (score, file): (FolderFile, URL) in zip(comparison.scores, copies.dropFirst()) {
            let song: SongReading? = try? await SongReader.read(
                file,
                recording: analysis,
                drumMap: drumMap,
                after: .unmeasured
            )
            if song?.alignment?.isReliable == true {
                sounding.insert(score)
            }
        }
        return RecordingFacts(
            duration: analysis.duration,
            title: await SongTags.read(from: recording).title,
            scores: sounding
        )
    }

    /// Compares each waiting MIDI file with the recordings beside it, so that the next plan can join them.
    ///
    /// - Parameter look: The content of the folder.
    /// - Throws: `FolderError.changed` if one of the files is new again, or the error of the system.
    func listen(to look: FolderLook) async throws {
        matches = []
        var known: [Comparison: RecordingFacts] = [:]
        for puzzle: PuzzlingFiles in plan(for: look).puzzles {
            let folders: [String] = puzzle.scores.first?.place.folders ?? []
            let map: DrumMap = try await drumMap(around: folders, of: look) ?? shelf.library.drumMap
            var facts: [FolderFile: RecordingFacts] = [:]
            for recording: FolderFile in puzzle.recordings {
                let comparison: Comparison = .init(recording: recording, scores: puzzle.scores)
                if heard[comparison] == nil {
                    await waitForPause()
                    heard[comparison] = try await look.withCopies(of: [recording] + puzzle.scores) { copies in
                        await Self.listen(to: comparison, in: copies, drumMap: map)
                    }
                }
                known[comparison] = heard[comparison]
                facts[recording] = heard[comparison]
            }
            matches += puzzle.matches(by: facts)
        }
        heard = known
    }
}
