import Notation
import PracticeCore

/// A song in the terms of the package that draws the notes.
struct SongPicture {
    /// The strokes of the song.
    let score: Notation.Score
    /// The bars of the song as a drummer counts them.
    let measures: [Measure]
    /// The fills and the loops of the drummer in sixteenth notes from the start of the song.
    let fills: [Range<Double>]

    /// Translates a song.
    init(_ song: Song) {
        score = Notation.Score(
            strokes: song.notes.map { note in
                Stroke(
                    position: note.position.sixteenths,
                    drum: note.instrument.lane.drum,
                    velocity: Int(note.velocity)
                )
            }
        )
        measures = song.practiceBars.map { bar in
            Measure(
                start: bar.range.lowerBound.sixteenths,
                end: bar.range.upperBound.sixteenths,
                beatLength: Position(ticks: bar.timeSignature.ticksPerBeat).sixteenths
            )
        }
        fills = song.spots.filter { spot in spot.kind == .fill }.map(\.range.sixteenths)
    }
}

extension Range where Bound == Position {
    /// The stretch in sixteenth notes from the start of the song.
    var sixteenths: Range<Double> { lowerBound.sixteenths..<upperBound.sixteenths }
}
