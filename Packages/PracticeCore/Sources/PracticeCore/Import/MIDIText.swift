/// Reads the texts of a MIDI file, whose format names no encoding for them.
enum MIDIText {
    /// The first byte that is no letter of the English alphabet and no usual sign.
    private static let firstAccented: UInt8 = 0x80

    // The numbers are bytes of the encodings, and the comment of each member names them.
    // swiftlint:disable no_magic_numbers

    /// The first bytes of a text in UTF-16 whose numbers begin with their higher byte.
    private static let highFirst: [UInt8] = [0xFE, 0xFF]
    /// The first bytes of a text in UTF-16 whose numbers begin with their lower byte.
    private static let lowFirst: [UInt8] = [0xFF, 0xFE]

    /// The letters of Windows in whose places the Mac has only rare signs.
    ///
    /// Unicode gives them the same numbers.
    private static let windowsLetters: [ClosedRange<UInt8>] = [0xC0...0xC6, 0xD6...0xFF]

    // swiftlint:enable no_magic_numbers

    /// The signs of the old encoding of the Mac from the first accented one on.
    ///
    /// `String` can read this encoding as well, but on Linux it mixes up the letters.
    private static let macSigns: [Character] = Array(
        "ÄÅÇÉÑÖÜáàâäãåçéèêëíìîïñóòôöõúùûü†°¢£§•¶ß®©™´¨≠ÆØ∞±≤≥¥µ∂∑∏π∫ªºΩæø"
            + "¿¡¬√ƒ≈∆«»…\u{A0}ÀÃÕŒœ–—“”‘’÷◊ÿŸ⁄€‹›ﬁﬂ‡·‚„‰ÂÊÁËÈÍÎÏÌÓÔ\u{F8FF}ÒÚÛÙıˆ˜¯˘˙˚¸˝˛ˇ"
    )

    /// Returns the text of some bytes: UTF-8, or else one of the encodings that programs used before.
    static func text(of bytes: [UInt8]) -> String {
        if let text: String = .init(validating: bytes, as: UTF8.self) ?? wideText(of: bytes) {
            return text
        }
        // The Mac has its own letters, quotation marks and dashes where Windows has hardly any letter of a name.
        let isFromWindows: Bool = bytes.allSatisfy { byte in
            byte < firstAccented || windowsLetters.contains { letters in letters.contains(byte) }
        }
        return isFromWindows
            ? String(bytes.map { byte in Character(Unicode.Scalar(byte)) })
            : macText(of: bytes)
    }

    /// Returns the text of some bytes in UTF-16, or nothing if they do not begin like one or hold no valid text.
    private static func wideText(of bytes: [UInt8]) -> String? {
        guard bytes.starts(with: highFirst) || bytes.starts(with: lowFirst) else {
            return nil
        }
        let places: StrideTo<Int> = stride(from: highFirst.count, to: bytes.count - 1, by: highFirst.count)
        let units: [UInt16] = places.map { index in
            let first: UInt16 = .init(bytes[index])
            let second: UInt16 = .init(bytes[index + 1])
            return bytes.starts(with: highFirst)
                ? first << UInt8.bitWidth | second : second << UInt8.bitWidth | first
        }
        return String(validating: units, as: UTF16.self)
    }

    /// Returns the text of some bytes in the old encoding of the Mac.
    private static func macText(of bytes: [UInt8]) -> String {
        let signs: [Character] = bytes.map { byte in
            byte < firstAccented ? Character(Unicode.Scalar(byte)) : macSigns[Int(byte - firstAccented)]
        }
        return String(signs)
    }
}
