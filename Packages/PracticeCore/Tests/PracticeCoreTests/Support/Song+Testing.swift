@testable import PracticeCore

extension Song {
    /// The index of the bar with the first stroke.
    var firstStrokeBar: Int? {
        notes.first.flatMap { note in
            practiceBars.firstIndex { bar in bar.range.contains(note.position) }
        }
    }

    /// Creates the song of a MIDI file that starts together with its recording.
    init(score: Score, audioDuration: Double?, edits: SongEdits) {
        self.init(file: score, placement: .unmeasured, audioDuration: audioDuration, edits: edits)
    }
}
