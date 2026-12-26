/// Puts the places of a song that are worth practising in order and names them.
struct SpotList {
    /// Two fills are twins if they share more than this part of their strokes.
    private static let twinShare: Double = 0.9

    /// The strokes of the song, each at its rounded place.
    let notes: [DrumNote]

    /// The bars of the song.
    let bars: [PracticeBar]

    /// The sections of the song.
    let sections: [Section]

    /// Returns the transitions between sections that no fill leads into.
    private func transitions(besides fills: [PositionRange]) -> [PositionRange] {
        let ends: Set<Position> = Set(fills.map(\.upperBound))
        return sections.dropFirst()
            .map(\.range.lowerBound)
            .filter { start in !ends.contains(start) }
            .map { start in start..<start }
    }

    /// Returns the places in the order of the song: found fills, transitions and the loops of the drummer.
    func spots(fills: [PositionRange], edits: SongEdits) -> [Spot] {
        let end: Position = bars.last?.range.upperBound ?? .zero
        let loops: Set<PositionRange> = Set(edits.loops.map { loop in loop.clamped(to: .zero..<end) })
        let places: [(SpotKind, [PositionRange])] = [
            (.fill, fills), (.transition, transitions(besides: fills)),
            (.loop, loops.filter { loop in !loop.isEmpty })
        ]
        let ordered: [(SpotID, PositionRange)] =
            places
            .flatMap { kind, ranges in ranges.map { range in (SpotID(kind: kind, range: range), range) } }
            .filter { place in !edits.removedSpots.contains(place.0) }
            .stablySorted { place in place.1.upperBound }
            .stablySorted { place in place.1.lowerBound }
        var numbers: [SpotKind: Int] = [:]
        var known: [(SpotID, BeatPattern)] = []
        return ordered.map { id, range in
            numbers[id.kind, default: 0] += 1
            let pattern: BeatPattern = .init(notes.inside(range), from: range.lowerBound)
            let twin: SpotID? = known.first { _, other in other.similarity(to: pattern) > Self.twinShare }?.0
            if id.kind == .fill, twin == nil {
                known.append((id, pattern))
            }
            return spot(
                id,
                range: range,
                number: numbers[id.kind] ?? 1,
                twin: id.kind == .fill ? twin : nil
            )
        }
    }

    /// Returns a place with everything that follows from where it is.
    private func spot(_ id: SpotID, range: PositionRange, number: Int, twin: SpotID?) -> Spot {
        let inside: Position = id.kind == .transition ? range.lowerBound.advanced(by: -1) : range.lowerBound
        let sectionIndex: Int = sections.lastIndex(atOrBefore: inside, by: \.range.lowerBound)
        let barIndex: Int = bars.lastIndex(atOrBefore: range.lowerBound, by: \.range.lowerBound)
        let bar: PracticeBar = bars[barIndex]
        let nextStart: Position? = sections.dropFirst(sectionIndex + 1).first?.range.lowerBound
        return Spot(
            id: id,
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
