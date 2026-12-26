// The numbers are those of the MIDI format, and the comment of each member names them.
// swiftlint:disable no_magic_numbers

/// Writes the bytes of a MIDI file.
struct MIDISketch {
    /// Something that happens at a tick of the file.
    struct Event {
        /// The number of ticks from the start of the track.
        var tick: Int

        /// The bytes after the time.
        var bytes: [UInt8]
    }

    /// The kind of the file: 0 for a single track, 1 for tracks that play together.
    var format: Int = 0

    /// The number of ticks in a quarter note, or a time base of video if the highest bit is set.
    var division: Int = 480

    /// The tracks, each with its events in the order of their ticks.
    var tracks: [[Event]]

    /// The bytes of the file.
    var bytes: [UInt8] {
        let header: [UInt8] = Self.number(format, count: 2) + Self.number(tracks.count, count: 2)
        return Self.chunk("MThd", header + Self.number(division, count: 2))
            + tracks.flatMap { events in Self.chunk("MTrk", Self.content(of: events)) }
    }

    /// Returns the bytes of a chunk.
    static func chunk(_ name: String, _ content: [UInt8]) -> [UInt8] {
        Array(name.utf8) + number(content.count, count: 4) + content
    }

    /// Returns the bytes of a number, the highest one first.
    static func number(_ value: Int, count: Int) -> [UInt8] {
        (0..<count).reversed().map { index in UInt8(value >> (index * 8) & 0xFF) }
    }

    /// Returns the bytes of a time: seven bits in each byte, and the highest bit in all but the last one.
    static func time(_ ticks: Int) -> [UInt8] {
        ticks < 0x80
            ? [UInt8(ticks)]
            : time(ticks >> 7).dropLast() + [UInt8(ticks >> 7 & 0x7F) | 0x80, UInt8(ticks & 0x7F)]
    }

    /// Returns the bytes of the events, each with the time since the one before.
    private static func content(of events: [Event]) -> [UInt8] {
        let ends: [Event] = events + [Event(tick: events.last?.tick ?? 0, bytes: [0xFF, 0x2F, 0])]
        return zip(ends, [0] + events.map(\.tick)).flatMap { event, last in
            time(event.tick - last) + event.bytes
        }
    }
}

// swiftlint:enable no_magic_numbers
