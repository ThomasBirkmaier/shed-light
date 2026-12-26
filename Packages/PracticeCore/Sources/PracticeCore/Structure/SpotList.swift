/// Puts the fills of a song in order and names them.
struct SpotList {
    /// Two fills are twins if they share more than this part of their strokes.
    private static let twinShare: Double = 0.9

    /// The strokes of the song.
    let notes: [DrumNote]

    /// The bars of the song.
    let bars: [PracticeBar]

    /// The sections of the song.
    let sections: [Section]

    /// Returns the fills in the order of the song, without those that the drummer removed.
    func spots(fills: [PositionRange], edits: SongEdits) -> [Spot] {
        let kept: [PositionRange] =
            fills
            .filter { fill in !edits.removedSpots.contains(SpotID(start: fill.lowerBound)) }
            .stablySorted(by: \.lowerBound)
        return zip(kept.indices, zip(kept, twins(of: kept)))
            .map { index, fill in spot(fill.0, number: index + 1, twin: fill.1) }
    }

    /// Returns for each fill the first one with nearly the same strokes, or nothing if it is the first.
    ///
    /// A fill takes the twin of the first fill that it resembles, even if it differs a little more from that twin.
    private func twins(of fills: [PositionRange]) -> [SpotID?] {
        var known: [(first: SpotID, pattern: BeatPattern)] = []
        return fills.map { fill in
            let pattern: BeatPattern = .init(notes.counted(in: fill), from: fill.lowerBound)
            let twin: SpotID? = known.first { other in
                other.pattern.similarity(to: pattern) > Self.twinShare
            }?.first
            known.append((first: twin ?? SpotID(start: fill.lowerBound), pattern: pattern))
            return twin
        }
    }

    /// Returns a fill with everything that follows from where it is.
    private func spot(_ range: PositionRange, number: Int, twin: SpotID?) -> Spot {
        let sectionIndex: Int = sections.lastIndex(atOrBefore: range.lowerBound, by: \.range.lowerBound)
        let barIndex: Int = bars.lastIndex(atOrBefore: range.lowerBound, by: \.range.lowerBound)
        let bar: PracticeBar = bars[barIndex]
        let nextStart: Position? = sections.dropFirst(sectionIndex + 1).first?.range.lowerBound
        return Spot(
            id: SpotID(start: range.lowerBound),
            number: number,
            range: range,
            sectionIndex: sectionIndex,
            barIndex: barIndex,
            beat: bar.range.lowerBound.distance(to: range.lowerBound) / bar.timeSignature.ticksPerBeat + 1,
            leadsToNextSection: range.upperBound == nextStart,
            twin: twin
        )
    }
}
