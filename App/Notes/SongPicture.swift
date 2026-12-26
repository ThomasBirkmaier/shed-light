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
        let spots: [Spot] = song.spots.filter { spot in spot.kind == .fill }
        fills = spots.map(\.range.sixteenths)
        let fillBars: Set<Int> = .init(spots.flatMap { spot in song.practiceBarIndices(of: spot.range) })
        measures = song.sections.flatMap { section in
            section.bars.map { index in
                let bar: PracticeBar = song.practiceBars[index]
                let hasFill: Bool = fillBars.contains(index)
                return Measure(
                    start: bar.range.lowerBound.sixteenths,
                    end: bar.range.upperBound.sixteenths,
                    beatLength: Position(ticks: bar.timeSignature.ticksPerBeat).sixteenths,
                    caption: Self.caption(ofBar: index, in: section, of: song, hasFill: hasFill)
                )
            }
        }
    }

    /// Returns what stands in a bar without its hits: its number, or the name of the section in the first bar.
    private static func caption(
        ofBar index: Int,
        in section: Section,
        of song: Song,
        hasFill: Bool
    ) -> Caption {
        let number: Int = index - section.bars.lowerBound + 1
        let name: String = number == 1 ? song.name(of: section) : String(number)
        return hasFill
            ? Caption(text: "\(name) Fill", tint: .fillCaption)
            : Caption(text: name, tint: section.groove?.tint ?? .plainCaption)
    }
}

extension Range where Bound == Position {
    /// The stretch in sixteenth notes from the start of the song.
    var sixteenths: Range<Double> { lowerBound.sixteenths..<upperBound.sixteenths }
}
