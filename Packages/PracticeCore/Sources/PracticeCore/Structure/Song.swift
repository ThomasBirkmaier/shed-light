/// A song with everything that follows from its score: bars, sections, fills and grooves.
///
/// A song never changes. An edit of the drummer makes a new one.
public struct Song: Hashable, Sendable {
    /// The number of bars without a stroke that make a rest.
    public static let minimumRestBars: Int = 4

    /// The score that the song follows from.
    public let score: Score

    /// The length of the audio in seconds, if it is known.
    public let audioDuration: Double?

    /// The changes of the drummer.
    public let edits: SongEdits

    /// The bars as the MIDI file counts them.
    public let bars: [Bar]

    /// The bars as a drummer counts them.
    public let practiceBars: [PracticeBar]

    /// The sections in the order of the song; there is at least one.
    public let sections: [Section]

    /// The places worth practising in the order of the song.
    public let spots: [Spot]

    /// The indices of the practice bars in each long stretch without a stroke.
    public let rests: [Range<Int>]

    /// The end of the last bar.
    public var end: Position { practiceBars.last?.range.upperBound ?? .zero }

    /// The strokes in the order of the song.
    public var notes: [DrumNote] { score.notes }

    /// The tempo of every place.
    public var tempoMap: TempoMap { score.tempoMap }

    /// The length of the song in seconds at its original tempo.
    public var duration: Double { tempoMap.seconds(at: end) }

    /// Creates the song of a score.
    ///
    /// The song ends with the bar that holds the last stroke or the end of the audio, whichever comes later.
    public init(score: Score, audioDuration: Double?, edits: SongEdits) {
        let lastStroke: Position = score.notes.last?.position.advanced(by: 1) ?? .zero
        let audioEnd: Position = audioDuration.map(score.tempoMap.position(atSeconds:)) ?? .zero
        let latest: Position = max(lastStroke, audioEnd)
        var starts: [SectionStart] = []
        let barGrid: BarGrid = .init(meterChanges: score.meterChanges, end: latest) { grid in
            starts = SectionStart.all(
                markers: score.markers,
                edits: edits,
                grid: grid,
                end: grid.bars.last?.range.upperBound ?? .zero
            )
            return Set(starts.map(\.position))
        }
        let rounded: [DrumNote] = score.notes.map(Self.rounded)
        let strokes: [ArraySlice<DrumNote>] = barGrid.practiceBars.map { bar in rounded.inside(bar.range) }
        let outline: [Section] = Self.outline(starts: starts, bars: barGrid.practiceBars)
        let finder: FillFinder = .init(bars: barGrid.practiceBars, notes: strokes)
        let fills: [PositionRange] = outline.flatMap { section in finder.fills(in: section.bars) }
        self.score = score
        self.audioDuration = audioDuration
        self.edits = edits
        bars = barGrid.bars
        practiceBars = barGrid.practiceBars
        sections = Self.withGrooves(outline, bars: barGrid.practiceBars, notes: strokes, fills: fills)
        spots = SpotList(notes: rounded, bars: barGrid.practiceBars, sections: outline)
            .spots(fills: fills, edits: edits)
        rests = Self.rests(in: strokes)
    }

    /// Returns the stroke at the nearest sixty-fourth note, for the comparison of strokes.
    private static func rounded(_ note: DrumNote) -> DrumNote {
        let steps: Int = note.position.ticks.nearestQuotient(dividedBy: Position.ticksPerSixtyFourth)
        return DrumNote(
            position: Position(ticks: steps * Position.ticksPerSixtyFourth),
            instrument: note.instrument,
            velocity: note.velocity
        )
    }

    /// Returns the sections without their grooves.
    private static func outline(starts: [SectionStart], bars: [PracticeBar]) -> [Section] {
        var occurrences: [String?: Int] = [:]
        return starts.enumerated().map { index, start in
            occurrences[start.name, default: 0] += 1
            let next: Position =
                starts.dropFirst(index + 1).first?.position ?? bars.last?.range.upperBound ?? .zero
            let first: Int = bars.firstIndex(atOrAfter: start.position, by: \.range.lowerBound)
            return Section(
                index: index,
                name: start.name,
                occurrence: occurrences[start.name] ?? 1,
                range: start.position..<next,
                bars: first..<bars.firstIndex(atOrAfter: next, by: \.range.lowerBound),
                groove: nil
            )
        }
    }

    /// Returns the sections with their grooves; bars with a fill do not count for a groove.
    private static func withGrooves(
        _ sections: [Section],
        bars: [PracticeBar],
        notes: [ArraySlice<DrumNote>],
        fills: [PositionRange]
    ) -> [Section] {
        var finder: GrooveFinder = .init()
        return sections.map { section in
            let plain: [(PracticeBar, ArraySlice<DrumNote>)] = section.bars
                .filter { index in !fills.contains { fill in fill.overlaps(bars[index].range) } }
                .map { index in (bars[index], notes[index]) }
            return Section(
                index: section.index,
                name: section.name,
                occurrence: section.occurrence,
                range: section.range,
                bars: section.bars,
                groove: finder.groove(of: plain)
            )
        }
    }

    /// Returns the long stretches of bars without a stroke.
    private static func rests(in notes: [ArraySlice<DrumNote>]) -> [Range<Int>] {
        var gaps: [Range<Int>] = []
        var start: Int = 0
        for (index, strokes): (Int, ArraySlice<DrumNote>) in notes.enumerated() where !strokes.isEmpty {
            gaps.append(start..<index)
            start = index + 1
        }
        gaps.append(start..<max(notes.count, start))
        return gaps.filter { gap in gap.count >= Self.minimumRestBars }
    }

    /// Returns the same song with other changes of the drummer.
    public func with(edits: SongEdits) -> Self {
        Self(score: score, audioDuration: audioDuration, edits: edits)
    }

    /// Returns the strokes in the given stretch.
    public func notes(in range: PositionRange) -> ArraySlice<DrumNote> { notes.inside(range) }

    /// Returns the index of the practice bar that holds the given place; the last one also holds what follows it.
    public func practiceBarIndex(at position: Position) -> Int {
        practiceBars.lastIndex(atOrBefore: position, by: \.range.lowerBound)
    }

    /// Returns the index of the section that holds the given place; the last one also holds what follows it.
    public func sectionIndex(at position: Position) -> Int {
        sections.lastIndex(atOrBefore: position, by: \.range.lowerBound)
    }

    /// Returns the line between two bars of the MIDI file that is nearest to the given place.
    public func nearestBarLine(to position: Position) -> Position {
        BarGrid.nearestBarLine(to: position, in: bars)
    }

    /// Returns the index of the given spot, or nothing if the song does not have it.
    public func spotIndex(of id: SpotID) -> Int? { spots.firstIndex { spot in spot.id == id } }
}
