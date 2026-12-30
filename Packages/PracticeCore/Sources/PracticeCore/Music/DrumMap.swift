/// Tells which instrument each MIDI key plays.
public struct DrumMap: Hashable, Codable, Sendable {
    // A name for each number would only repeat the instrument next to it.
    // swiftlint:disable no_magic_numbers

    /// The drum keys of General MIDI.
    public static let generalMIDI: Self = .init(instruments: [
        35: .kick, 36: .kick, 37: .sideStick, 38: .snare, 39: .clap, 40: .snare, 41: .floorTom,
        42: .hiHatClosed,
        43: .floorTom, 44: .hiHatPedal, 45: .tom3, 46: .hiHatOpen, 47: .tom2, 48: .tom2, 49: .crashLeft,
        50: .tom1, 51: .ride, 52: .china, 53: .rideBell, 55: .splash, 57: .crashRight, 59: .ride
    ])

    // swiftlint:enable no_magic_numbers

    /// The instrument of each key that has one.
    public let instruments: [UInt8: DrumInstrument]

    /// Creates a map from the instruments of the keys.
    public init(instruments: [UInt8: DrumInstrument]) {
        self.instruments = instruments
    }

    /// Returns the map with another instrument for a key, or with none.
    public func assigning(_ instrument: DrumInstrument?, toKey key: UInt8) -> Self {
        var instruments: [UInt8: DrumInstrument] = instruments
        instruments[key] = instrument
        return Self(instruments: instruments)
    }

    /// Returns the map with each drum that a changed map has got since an older version of this one.
    ///
    /// - Parameters:
    ///   - changed: The map that somebody has changed, or nothing if there is none.
    ///   - older: The version from which it comes, or nothing if nobody knows it. No change counts then.
    /// - Returns: This map, in which each key with a change has the drum of the changed one, or none.
    func keepingChanges(of changed: Self?, since older: Self?) -> Self {
        guard let changed: Self, let older: Self else {
            return self
        }
        return Set(changed.instruments.keys).union(older.instruments.keys)
            .filter { key in changed.instruments[key] != older.instruments[key] }
            .reduce(self) { map, key in map.assigning(changed.instruments[key], toKey: key) }
    }

    /// Returns the instrument of the given key, or `other` for a key without one.
    public func instrument(forKey key: UInt8) -> DrumInstrument { instruments[key] ?? .other }
}
