/// What a song is made of before anything is derived from it: strokes, tempo, time signatures and markers.
///
/// It starts with the MIDI file, or with the empty bars that a `SongPlacement` puts before the file.
public struct Score: Hashable, Sendable {
    /// The strokes in the order of their positions.
    public let notes: [DrumNote]

    /// The tempo of every place.
    public let tempoMap: TempoMap

    /// The time signatures in the order of their positions; the first one is at the start.
    public let meterChanges: [MeterChange]

    /// The markers in the order of their positions.
    public let markers: [Marker]

    /// What the import noticed in the file, or the values of an empty file for a score that comes from none.
    public let source: ScoreSource

    /// Creates a score from parts in any order.
    ///
    /// Repeated strokes, changes and markers count once. The last of several time signatures at one place holds,
    /// and 4/4 holds before the first one.
    public init(
        notes: [DrumNote],
        tempoChanges: [TempoChange],
        meterChanges: [MeterChange],
        markers: [Marker],
        source: ScoreSource
    ) {
        self.notes = Self.withoutRepeats(notes)
        tempoMap = TempoMap(changes: tempoChanges)
        self.meterChanges = Self.inOrder(meterChanges)
        self.markers = Self.withoutRepeats(markers)
        self.source = source
    }

    /// Returns the strokes in order, with the strongest of several strokes of an instrument at one place.
    private static func withoutRepeats(_ notes: [DrumNote]) -> [DrumNote] {
        let ordered: [DrumNote] = notes.sorted { first, second in
            if first.position != second.position {
                return first.position < second.position
            }
            if first.instrument != second.instrument {
                return first.instrument.rawValue < second.instrument.rawValue
            }
            return first.velocity > second.velocity
        }
        var result: [DrumNote] = []
        for note: DrumNote in ordered
        where result.last?.position != note.position || result.last?.instrument != note.instrument {
            result.append(note)
        }
        return result
    }

    /// Returns the markers in order, each one once.
    private static func withoutRepeats(_ markers: [Marker]) -> [Marker] {
        var known: Set<Marker> = []
        return markers.stablySorted(by: \.position).filter { marker in known.insert(marker).inserted }
    }

    /// Returns the time signatures in order, starting with one at the start of the song.
    private static func inOrder(_ changes: [MeterChange]) -> [MeterChange] {
        var result: [MeterChange] = [MeterChange(position: .zero, timeSignature: .standard)]
        for change: MeterChange in changes.stablySorted(by: \.position) {
            if result.last?.position == change.position {
                result.removeLast()
            }
            result.append(change)
        }
        return result
    }
}
