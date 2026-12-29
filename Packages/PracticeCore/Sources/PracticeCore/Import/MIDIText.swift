private import Foundation

/// Reads the texts of a MIDI file, whose format names no encoding for them.
enum MIDIText {
    /// The first byte that is no letter of the English alphabet and no usual sign.
    private static let firstAccented: UInt8 = 0x80

    // The numbers are bytes of the encodings, and the comment of each member names them.
    // swiftlint:disable no_magic_numbers

    /// The first bytes of a text in UTF-16.
    private static let wideStarts: [[UInt8]] = [[0xFE, 0xFF], [0xFF, 0xFE]]

    /// The letters of Windows in whose places the Mac has only rare signs.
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
        if let text: String = .init(bytes: bytes, encoding: .utf8) {
            return text
        }
        let isWide: Bool = wideStarts.contains(where: bytes.starts)
        if isWide, let text: String = .init(bytes: bytes, encoding: .utf16) {
            return text
        }
        // The Mac has its own letters, quotation marks and dashes where Windows has hardly any letter of a name.
        let isFromWindows: Bool = bytes.allSatisfy { byte in
            byte < firstAccented || windowsLetters.contains { letters in letters.contains(byte) }
        }
        return isFromWindows ? String(bytes: bytes, encoding: .windowsCP1252) ?? "" : macText(of: bytes)
    }

    /// Returns the text of some bytes in the old encoding of the Mac.
    private static func macText(of bytes: [UInt8]) -> String {
        let signs: [Character] = bytes.map { byte in
            byte < firstAccented ? Character(Unicode.Scalar(byte)) : macSigns[Int(byte - firstAccented)]
        }
        return String(signs)
    }
}
