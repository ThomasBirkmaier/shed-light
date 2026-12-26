// The numbers are those of the MIDI format, and the comment of each function names them.
// swiftlint:disable no_magic_numbers

extension MIDISketch.Event {
    /// A stroke of the strength 100 on a key, on the channel for drums.
    static func note(_ key: UInt8, at tick: Int) -> Self { note(key, at: tick, velocity: 100) }

    /// A stroke of the given strength on a key, on the channel for drums.
    static func note(_ key: UInt8, at tick: Int, velocity: UInt8) -> Self {
        Self(tick: tick, bytes: [0x99, key, velocity])
    }

    /// A stroke of the strength 100 on a key, on the first channel.
    static func melodyNote(_ key: UInt8, at tick: Int) -> Self { Self(tick: tick, bytes: [0x90, key, 100]) }

    /// A tempo in microseconds per quarter note.
    static func tempo(_ microseconds: Int, at tick: Int) -> Self {
        let digits: [UInt8] = [16, 8, 0].map { shift in UInt8(microseconds >> shift & 0xFF) }
        return Self(tick: tick, bytes: [0xFF, 0x51, 3] + digits)
    }

    /// A time signature; the note value is a power of two.
    static func meter(_ beats: UInt8, power: UInt8, at tick: Int) -> Self {
        Self(tick: tick, bytes: [0xFF, 0x58, 4, beats, power, 24, 8])
    }

    /// A marker.
    static func marker(_ name: String, at tick: Int) -> Self {
        Self(tick: tick, bytes: [0xFF, 0x06, UInt8(name.utf8.count)] + Array(name.utf8))
    }
}

// swiftlint:enable no_magic_numbers
