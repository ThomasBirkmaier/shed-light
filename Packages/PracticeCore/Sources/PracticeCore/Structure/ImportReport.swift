/// What the app understood of a song, for a person who compares it with the source.
public struct ImportReport: Hashable, Sendable {
    /// Something that a person should look at, although the song works.
    public enum Hint: Hashable, Sendable {
        /// The file names no tempo at its start, so the song starts with 120 quarter notes per minute.
        case assumedTempo

        /// The file names no time signature at its start, so the song starts with 4/4.
        case assumedTimeSignature

        /// A new time signature starts within a bar of the file and cuts it short; the numbers name those bars.
        case cutBars([Int])

        /// This number of markers lies behind the end of the song.
        case ignoredMarkers(Int)

        /// The song has no fill that the app can find.
        case noFills

        /// The file has no marker, so the song is a single section until the drummer divides it.
        case noMarkers

        /// These keys have no instrument; the numbers count the strokes on each of them.
        case unknownKeys([UInt8: Int])
    }

    /// The first stroke, or nothing for a song without one.
    public let firstStroke: ReportedPlace?

    /// The number of strokes.
    public let strokeCount: Int

    /// The number of parts of the file that hold strokes.
    public let partCount: Int

    /// The number of those parts that count as drums.
    public let drumPartCount: Int

    /// The number of bars as the MIDI file counts them.
    public let barCount: Int

    /// The number of bars as a drummer counts them.
    public let practiceBarCount: Int

    /// The different time signatures of the file in the order in which they occur.
    public let timeSignatures: [TimeSignature]

    /// The number of stretches with a tempo of their own.
    public let tempoCount: Int

    /// The slowest and the fastest tempo in quarter notes per minute.
    public let beatsPerMinute: ClosedRange<Double>

    /// The number of sections.
    public let sectionCount: Int

    /// The number of fills that the app found and the drummer kept.
    public let fillCount: Int

    /// What a person should look at.
    public let hints: [Hint]

    /// Creates the report of a song.
    public init(of song: Song) {
        let used: [TempoChange] = song.tempoMap.changes.filter { change in change.position < song.end }
        let tempos: [Double] = used.map(\.beatsPerMinute)
        firstStroke = song.notes.first.map { note in ReportedPlace(of: note.position, in: song) }
        strokeCount = song.notes.count
        partCount = song.score.source.partCount
        drumPartCount = song.score.source.drumPartCount
        barCount = song.bars.count
        practiceBarCount = song.practiceBars.count
        timeSignatures = song.bars.map(\.timeSignature).reduce(into: []) { known, signature in
            if !known.contains(signature) {
                known.append(signature)
            }
        }
        tempoCount = tempos.count
        beatsPerMinute = (tempos.min() ?? 0)...(tempos.max() ?? 0)
        sectionCount = song.sections.count
        fillCount = song.spots.count { spot in spot.kind == .fill }
        hints = Self.hints(for: song)
    }

    /// Returns what a person should look at.
    private static func hints(for song: Song) -> [Hint] {
        let source: ScoreSource = song.score.source
        let cutBars: [Int] = song.bars
            .filter { bar in bar.range.length < bar.timeSignature.ticksPerBar }
            .map(\.number)
        let ignored: Int = song.score.markers.count { marker in
            song.nearestBarLine(to: marker.position) >= song.end
        }
        let hasFills: Bool = song.with(edits: .unchanged).spots.contains { spot in spot.kind == .fill }
        let possible: [Hint?] = [
            source.namesTempo ? nil : .assumedTempo,
            source.namesTimeSignature ? nil : .assumedTimeSignature,
            cutBars.isEmpty ? nil : .cutBars(cutBars),
            ignored == 0 ? nil : .ignoredMarkers(ignored),
            song.score.markers.isEmpty ? .noMarkers : nil,
            hasFills ? nil : .noFills,
            source.unknownKeys.isEmpty ? nil : .unknownKeys(source.unknownKeys)
        ]
        return possible.compactMap(\.self)
    }
}
