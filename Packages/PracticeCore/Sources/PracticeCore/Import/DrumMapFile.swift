/// Reads the drum maps of Addictive Drums 2, which are text files with the extension `AD2Map`.
///
/// Such a file gives each MIDI key the number of a stroke. The numbers follow the order in which the keymap of the
/// program lists the strokes. The program lets a drummer put any cymbal in any place, so the crashes, the splash and
/// the china are only the usual choice.
public enum DrumMapFile: Sendable {
    /// The start of a line that gives a key its stroke.
    private static let keyPrefix: String = "MAP_KeyMap_"

    /// The keys of MIDI.
    private static let keys: ClosedRange<UInt8> = 0...127

    private static let lineEnds: [UInt8] = Array("\r\n".utf8)

    /// The number of words that matter in a line: the name and the value.
    private static let wordCount: Int = 2

    /// The number for a key without a stroke.
    private static let noStroke: Int = 0

    // A name for each number would only repeat the instrument next to it.
    // swiftlint:disable no_magic_numbers

    /// The instruments of the strokes; chokes, sticks and percussion are not among them.
    private static let instruments: [ClosedRange<Int>: DrumInstrument] = [
        1...1: .kick, 2...4: .snare, 5...5: .sideStick, 6...6: .snare, 7...7: .sideStick, 9...9: .hiHatPedal,
        10...14: .hiHatClosed, 15...19: .hiHatOpen, 20...20: .hiHatPedal, 21...21: .ride, 22...22: .rideBell,
        23...23: .ride, 25...26: .floorTom, 27...28: .tom3, 29...30: .tom2, 31...32: .tom1,
        34...34: .crashLeft,
        36...36: .crashRight, 38...38: .splash, 69...69: .china
    ]

    // swiftlint:enable no_magic_numbers

    /// Returns the map in the bytes of a file, or nothing if they hold none.
    ///
    /// A key whose stroke has no instrument stays without one, so the report of an import names it.
    public static func drumMap(from bytes: [UInt8]) -> DrumMap? {
        var known: [UInt8: DrumInstrument] = [:]
        var hasKeys: Bool = false
        for line: ArraySlice<UInt8> in bytes.split(whereSeparator: Self.lineEnds.contains) {
            guard let text: String = .init(validating: line, as: UTF8.self),
                let (key, stroke): (UInt8, Int) = Self.entry(in: text)
            else {
                continue
            }
            hasKeys = hasKeys || stroke != Self.noStroke
            known[key] = Self.instruments.first { entry in entry.key.contains(stroke) }?.value
        }
        return hasKeys ? DrumMap(instruments: known) : nil
    }

    /// Returns the key and the stroke of a line, or nothing if the line holds something else.
    private static func entry(in line: String) -> (UInt8, Int)? {
        let parts: [Substring] = line.split(separator: "=")
        let words: [Substring] = parts.compactMap { part in
            part.split { character in character.isWhitespace || character == "," }.first
        }
        guard let name: Substring = words.first, words.count == Self.wordCount,
            name.hasPrefix(Self.keyPrefix),
            let key: UInt8 = .init(name.dropFirst(Self.keyPrefix.count)), Self.keys.contains(key),
            let stroke: Int = .init(words[1])
        else {
            return nil
        }
        return (key, stroke)
    }
}
