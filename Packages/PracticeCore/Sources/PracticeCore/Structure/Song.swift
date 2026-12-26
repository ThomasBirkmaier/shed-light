/// A song with everything that follows from its score: bars, sections, fills and grooves.
///
/// A song never changes. An edit of the drummer makes a new one.
public struct Song: Hashable, Sendable {
    /// The number of bars without a stroke that make a rest.
    public static let minimumRestBars: Int = 4

    /// The length in seconds by which a recording can go beyond a bar without another bar for it.
    ///
    /// A MIDI file rounds its tempos, and an audio format adds a little silence, so a recording that ends with a bar
    /// can last a moment longer.
    private static let audioOverhang: Double = 0.05

    /// The score of the MIDI file, before it has a place in the recording.
    let file: Score

    /// The place of the MIDI file in the recording.
    public let placement: SongPlacement

    /// The score that the song follows from: the MIDI file behind the empty bars of its placement.
    public let score: Score

    /// The length of the audio in seconds, if it is known.
    public let audioDuration: Double?

    /// The changes of the drummer.
    public let edits: SongEdits

    /// The bars with the time signatures of the MIDI file, from the empty bars before it on.
    public let bars: [Bar]

    /// The bars as a drummer counts them.
    public let practiceBars: [PracticeBar]

    /// The sections in the order of the song; there is at least one.
    public let sections: [Section]

    /// The fills in the order of the song.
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

    /// Creates the song of a MIDI file at its place in the recording.
    ///
    /// The song ends with the bar that holds the last stroke or the end of the audio, whichever comes later.
    public init(file: Score, placement: SongPlacement, audioDuration: Double?, edits: SongEdits) {
        let placed: Score = file.behind(placement.leadIn)
        let lastStroke: Position = placed.notes.last?.position.nearestSixtyFourth.advanced(by: 1) ?? .zero
        let audioEnd: Position =
            audioDuration.map { seconds in
                placed.tempoMap.position(atSeconds: seconds - placement.audioOffset - Self.audioOverhang)
            } ?? .zero
        let latest: Position = max(lastStroke, audioEnd)
        var starts: [SectionStart] = []
        let barGrid: BarGrid = .init(meterChanges: placed.meterChanges, end: latest) { grid in
            starts = SectionStart.all(
                markers: placed.markers,
                edits: edits,
                grid: grid,
                end: grid.bars.last?.range.upperBound ?? .zero
            )
            return Set(starts.map(\.position))
        }
        let strokes: [ArraySlice<DrumNote>] = barGrid.practiceBars.map { bar in
            placed.notes.counted(in: bar.range)
        }
        let outline: [Section] = Self.outline(starts: starts, bars: barGrid.practiceBars)
        let fills: [PositionRange] = Self.fills(in: outline, bars: barGrid.practiceBars, notes: strokes)
        self.file = file
        self.placement = placement
        score = placed
        self.audioDuration = audioDuration
        self.edits = edits
        bars = barGrid.bars
        practiceBars = barGrid.practiceBars
        sections = Self.withGrooves(outline, bars: barGrid.practiceBars, notes: strokes, fills: fills)
        spots = SpotList(notes: placed.notes, bars: barGrid.practiceBars, sections: outline)
            .spots(fills: fills, edits: edits)
        rests = Self.rests(in: strokes)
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

    /// Returns the fills of all sections.
    ///
    /// The bars before the first stroke belong to no beat, so they must not count when bars are compared.
    private static func fills(
        in sections: [Section],
        bars: [PracticeBar],
        notes: [ArraySlice<DrumNote>]
    ) -> [PositionRange] {
        let first: Int = notes.firstIndex { strokes in !strokes.isEmpty } ?? notes.count
        let finder: FillFinder = .init(bars: Array(bars[first...]), notes: Array(notes[first...]))
        return sections.flatMap { section in
            finder.fills(
                in: max(section.bars.lowerBound - first, 0)..<max(section.bars.upperBound - first, 0)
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
    public func with(edits: SongEdits) -> Self { with(edits: edits, placement: placement) }

    /// Returns the same song with other changes of the drummer and at another place in the recording.
    func with(edits: SongEdits, placement: SongPlacement) -> Self {
        Self(file: file, placement: placement, audioDuration: audioDuration, edits: edits)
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
