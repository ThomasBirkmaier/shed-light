import Foundation
import PracticeCore
import SongFolder

/// Finds out what the recordings of a song have in common with each other and with the MIDI file.
extension HeardRecordings {
    /// Compares the recordings that a drummer hands over for one song.
    ///
    /// - Parameters:
    ///   - question: The MIDI file and the recordings; one that the app cannot read is like no other one.
    ///   - drumMap: The drum of each key.
    ///   - ear: Listens to the recordings.
    /// - Returns: What the app heard.
    static func listen(
        for question: SoundQuestion,
        drumMap: DrumMap,
        by ear: RecordingEar
    ) async -> Self {
        var facts: [URL: Fact] = [:]
        var pairs: Set<Pair> = []
        for recording: URL in question.recordings {
            guard let analysis: RecordingAnalysis = try? await ear.listen(to: recording) else {
                continue
            }
            let song: SongReading? = try? await SongReader.read(
                question.score,
                recording: analysis,
                drumMap: drumMap,
                after: .unmeasured
            )
            for other: URL in facts.keys {
                if let comparison: SoundComparison = try? await ear.compare(recording, with: other) {
                    pairs.formUnion(Self.pairs(comparison, of: recording, and: other))
                }
            }
            let strokesStart: Double? = song?.alignment.flatMap { place in
                place.isFound ? place.offset : nil
            }
            facts[recording] = .init(strokesStart: strokesStart, duration: analysis.duration)
        }
        return Self(question, facts: facts, pairs: pairs)
    }

    /// Returns which one of two recordings sounds in the other one, or both if that is open.
    private static func pairs(_ comparison: SoundComparison, of one: URL, and other: URL) -> [Pair] {
        switch comparison {
        case .different:
            []

        case .holdsOther:
            [Pair(whole: one, part: other)]

        case .isInOther:
            [Pair(whole: other, part: one)]

        case .overlapping:
            [Pair(whole: one, part: other), Pair(whole: other, part: one)]
        }
    }
}
