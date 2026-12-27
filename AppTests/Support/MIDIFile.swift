/// Writes a small MIDI file with one stroke on each beat.
enum MIDIFile {
    /// The number of beats in a bar.
    private static let beats: Int = 4
    /// The key of the kick in the map of General MIDI.
    private static let kick: UInt8 = 36
    /// The number of digits of a byte.
    private static let digits: Int = 2
    /// The number of digits of a number with four bytes.
    private static let longDigits: Int = 8
    /// The number of digits of the length of a beat.
    private static let tempoDigits: Int = 6
    /// The base of the digits.
    private static let base: Int = 16
    /// The length of a beat in seconds at 120 beats per minute.
    static let secondsPerBeat: Double = 0.5
    private static let microsecondsPerSecond: Double = 1_000_000

    /// Returns the bytes of a file at 120 beats per minute in 4/4 with a stroke on each beat.
    static func bytes(bars: Int, keys: [UInt8]) -> [UInt8] {
        bytes(bars: bars, keys: keys, rests: [], secondsPerBeat: secondsPerBeat)
    }

    /// Returns the bytes of a file in 4/4.
    ///
    /// - Parameters:
    ///   - bars: The number of bars.
    ///   - keys: The keys of the first strokes; the kick takes all others.
    ///   - rests: The beats without a stroke, counted from 0.
    ///   - secondsPerBeat: The length of a beat.
    /// - Returns: A file with one track and 96 ticks in a quarter note.
    static func bytes(bars: Int, keys: [UInt8], rests: Set<Int>, secondsPerBeat: Double) -> [UInt8] {
        let tempo: String =
            "00FF5103" + text(Int(secondsPerBeat * microsecondsPerSecond), digits: tempoDigits)
        let meter: String = "00FF580404021808"
        let strokes: [String] = (0..<(bars * beats)).map { index in
            let key: String = text(Int(index < keys.count ? keys[index] : kick), digits: digits)
            // A stroke without any force counts as none.
            let force: String = rests.contains(index) ? "00" : "64"
            return "0099\(key)\(force)" + "6089\(key)00"
        }
        let events: String = tempo + meter + strokes.joined() + "00FF2F00"
        let header: String = "4D546864" + "00000006" + "0000" + "0001" + "0060"
        return bytes(of: header + "4D54726B" + text(events.count / digits, digits: longDigits) + events)
    }

    /// Writes a number with a fixed number of digits.
    private static func text(_ number: Int, digits: Int) -> String {
        let text: String = .init(number, radix: base)
        return String(repeating: "0", count: digits - text.count) + text
    }

    /// Reads bytes that are written with two digits each.
    private static func bytes(of text: String) -> [UInt8] {
        stride(from: 0, to: text.count, by: digits).compactMap { start in
            UInt8(text.dropFirst(start).prefix(digits), radix: base)
        }
    }
}
