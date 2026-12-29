/// Turns a MIDI file into a score.
///
/// The first tick of the file is the start of the score, so every stroke keeps the place that the file gives it. Where
/// the score starts in the recording is up to the `SongPlacement`.
public struct MIDIImporter: Sendable {
    /// The keys that a part must use at least once to count as drums away from the channel for drums.
    private static let coreLanes: Set<DrumLane> = [.crashLeft, .crashRight, .hiHat, .kick, .ride, .snare]

    /// The cymbals, which can have a part of their own beside a whole drum kit.
    private static let cymbals: Set<DrumLane> = [.china, .crashLeft, .crashRight, .hiHat, .ride, .splash]

    /// The share of strokes with an instrument that a part must exceed to count as drums away from that channel.
    private static let minimumKnownShare: Double = 0.9

    /// The instrument of each key.
    private let drumMap: DrumMap

    /// Creates an importer that reads the keys with the given map.
    public init(drumMap: DrumMap) {
        self.drumMap = drumMap
    }

    /// Tells whether a drummer could play an ordinary beat on these drums.
    private static func isWholeKit(_ drums: Set<DrumLane>) -> Bool {
        drums.isSuperset(of: [.kick, .snare]) && !drums.isDisjoint(with: [.hiHat, .ride])
    }

    /// Reads the bytes of a MIDI file.
    ///
    /// The strokes come from every part on the channel for drums. Without one, they come from the parts that look like
    /// drums, and without those from the part with the most notes. A bass or a guitar can use the keys of the drums,
    /// so only cymbals join a part that holds a whole drum kit already.
    public func score(from bytes: [UInt8]) throws(MIDIImportError) -> Score {
        let events: MIDIEvents = try MIDIFile(bytes).events
        let parts: [MIDIPart: [MIDIStroke]] = .init(grouping: events.strokes, by: \.part)
        guard !parts.isEmpty else {
            throw .noNotes
        }
        let drumParts: Set<MIDIPart> = drumParts(of: parts)
        let strokes: [MIDIStroke] = events.strokes.filter { stroke in drumParts.contains(stroke.part) }
        let notes: [DrumNote] = strokes.map { stroke in
            DrumNote(
                position: stroke.position,
                instrument: drumMap.instrument(forKey: stroke.key),
                velocity: stroke.velocity
            )
        }
        let keys: [UInt8: Int] = Dictionary(grouping: strokes, by: \.key).mapValues(\.count)
        return Score(
            notes: notes,
            tempoChanges: events.tempoChanges,
            meterChanges: events.meterChanges,
            markers: events.markers,
            source: ScoreSource(
                partCount: parts.count,
                drumPartCount: drumParts.count,
                keys: keys,
                unknownKeys: keys.filter { entry in drumMap.instruments[entry.key] == nil },
                namesTempo: events.tempoChanges.contains { change in change.position == .zero },
                namesTimeSignature: events.meterChanges.contains { change in change.position == .zero }
            )
        )
    }

    /// Returns the parts that hold the drums.
    private func drumParts(of parts: [MIDIPart: [MIDIStroke]]) -> Set<MIDIPart> {
        let onDrumChannel: Set<MIDIPart> = .init(parts.keys.filter(\.isOnDrumChannel))
        guard onDrumChannel.isEmpty else {
            return onDrumChannel
        }
        let known: [MIDIPart: Set<DrumLane>] = parts.mapValues(drums)
            .filter { part in !part.value.isEmpty }
        let alike: [MIDIPart: Set<DrumLane>] = known.filter { part in
            !Self.coreLanes.isDisjoint(with: part.value)
        }
        let kits: [MIDIPart: Set<DrumLane>] = alike.filter { part in Self.isWholeKit(part.value) }
        guard kits.isEmpty else {
            let onlyCymbals: [MIDIPart: Set<DrumLane>] = known.filter { part in
                part.value.isSubset(of: Self.cymbals)
            }
            return Set(kits.keys).union(onlyCymbals.keys)
        }
        guard alike.isEmpty else {
            let joined: Set<DrumLane> = Set(alike.values.joined())
            // If the drums of a kit have a part each, so can the toms and the china.
            let others: [MIDIPart: Set<DrumLane>] = known.filter { part in
                Self.isWholeKit(joined) && joined.isDisjoint(with: part.value)
            }
            return Set(alike.keys).union(others.keys)
        }
        let largest: MIDIPart? = parts.keys
            .sorted { first, second in (first.track, first.channel) < (second.track, second.channel) }
            .max { first, second in (parts[first]?.count ?? 0) < (parts[second]?.count ?? 0) }
        return Set([largest].compactMap(\.self))
    }

    /// Returns the drums of a part, or none if too many of its strokes have no instrument.
    private func drums(of strokes: [MIDIStroke]) -> Set<DrumLane> {
        let lanes: [DrumLane] = strokes.compactMap { stroke in drumMap.instruments[stroke.key]?.lane }
        return Double(lanes.count) > Double(strokes.count) * Self.minimumKnownShare ? Set(lanes) : []
    }
}
