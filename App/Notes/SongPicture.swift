import Notation
import PracticeCore

/// A song in the terms of the package that draws the notes.
struct SongPicture {
    /// A section with its name.
    struct NamedSection {
        /// The time of the section in sixteenth notes from the start of the song.
        let range: Range<Double>
        /// The name.
        let name: String
    }

    /// The bars, the fills and the hits.
    let song: NotedSong
    /// The sections in the order of the song.
    let sections: [NamedSection]
    /// The whole song in miniature.
    let miniature: Miniature

    /// Translates a song.
    init(_ song: Song) {
        let score: Notation.Score = .init(
            strokes: song.notes.map { note in
                Stroke(
                    position: note.position.sixteenths,
                    drum: note.instrument.drum,
                    velocity: Int(note.velocity)
                )
            }
        )
        let fills: [Range<Double>] = song.spots.map(\.range.sixteenths)
        let fillBars: Set<Int> = .init(song.spots.flatMap { spot in song.practiceBarIndices(of: spot.range) })
        let measures: [Measure] = song.sections.flatMap { section in
            section.bars.map { index in
                let bar: PracticeBar = song.practiceBars[index]
                let number: Int = index - section.bars.lowerBound + 1
                let name: String = number == 1 ? song.name(of: section) : String(number)
                return Measure(
                    start: bar.range.lowerBound.sixteenths,
                    end: bar.range.upperBound.sixteenths,
                    beatLength: Position(ticks: bar.timeSignature.ticksPerBeat).sixteenths,
                    number: number,
                    beatsPerBar: bar.timeSignature.beats,
                    caption: name + (fillBars.contains(index) ? " Fill" : "")
                )
            }
        }
        self.song = NotedSong(measures: measures, fills: fills, score: score)
        sections = song.sections.map { section in
            NamedSection(range: section.range.sixteenths, name: song.name(of: section))
        }
        miniature = Miniature(measures: measures, score: score, fills: fills)
    }
}

extension Range where Bound == Position {
    /// The stretch in sixteenth notes from the start of the song.
    var sixteenths: Range<Double> { lowerBound.sixteenths..<upperBound.sixteenths }
}
