/// Puts the places of a song that are worth practising in order and names them.
struct SpotList {
    /// Two fills are twins if they share more than this part of their strokes.
    private static let twinShare: Double = 0.9

    /// The strokes of the song.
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
            .stablySorted { place in place.1.upperBound }
            .stablySorted { place in place.1.lowerBound }
        let groups: [[SpotID]] = groups(of: ordered.filter { place in place.0.kind == .fill })
        let kept: [(SpotID, PositionRange)] = ordered.filter { place in
            !edits.removedSpots.contains(place.0)
        }
        var numbers: [SpotKind: Int] = [:]
        return kept.map { id, range in
            numbers[id.kind, default: 0] += 1
            let group: [SpotID] = groups.first { group in group.contains(id) } ?? [id]
            let first: SpotID? = group.first { other in !edits.removedSpots.contains(other) }
            return spot(
                id,
                range: range,
                number: numbers[id.kind] ?? 1,
                twin: first == id ? nil : first,
                group: group
            )
        }
    }

    /// Returns the fills in groups of twins, each in the order of the song.
    ///
    /// A fill joins the group of the first fill that it resembles, even if it differs a little more from others there.
    private func groups(of fills: [(SpotID, PositionRange)]) -> [[SpotID]] {
        var groups: [[SpotID]] = []
        var known: [(Int, BeatPattern)] = []
        for (id, range): (SpotID, PositionRange) in fills {
            let pattern: BeatPattern = .init(notes.counted(in: range), from: range.lowerBound)
            let twin: Int? = known.first { _, other in other.similarity(to: pattern) > Self.twinShare }?.0
            let group: Int = twin ?? groups.count
            if group == groups.count {
                groups.append([])
            }
            groups[group].append(id)
            known.append((group, pattern))
        }
        return groups
    }

    /// Returns a place with everything that follows from where it is.
    private func spot(
        _ id: SpotID,
        range: PositionRange,
        number: Int,
        twin: SpotID?,
        group: [SpotID]
    ) -> Spot {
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
            twin: twin,
            group: group
        )
    }
}
