/// Reads the name of a file: the song that it belongs to and the part of the song that it holds.
///
/// Music programs and drummers write the part before or after the name of the song, such as "Song Drums".
nonisolated struct PartName: Hashable {
    /// The words for a recording of the drums alone.
    private static let drums: Set<String> = ["drum", "drums"]
    /// The words for a click, which a recording should do without.
    private static let click: Set<String> = ["click", "klick", "metronome"]
    /// The words that turn the one after them around, as in "Song without drums".
    private static let negations: Set<[String]> = [
        ["minus"], ["no"], ["ohne"], ["w", "o"], ["without"], ["wo"]
    ]
    /// The words for a recording of all others.
    private static let band: Set<String> = ["backing", "band", "instrumental", "playback"]

    /// The name of the song as the file writes it, or nothing if the name says only the part.
    let title: String
    /// The words of the title in small letters.
    let song: String
    /// The part, or nothing if the name does not say it.
    let part: RecordingPart?

    /// Reads a name without its extension.
    init(_ name: String) {
        var words: [Substring] = Self.words(of: name)
        var found: RecordingPart?
        // A name can say more than one thing, as in "Song without click without drums".
        while let last: String = words.last?.lowercased() {
            let negation: Int = Self.negationLength(at: words.dropLast())
            let isNegated: Bool = negation > 0
            if Self.drums.contains(last) {
                found = found ?? (isNegated ? .band : .drums)
            } else if Self.band.contains(last), !isNegated {
                found = found ?? .band
            } else if !(Self.click.contains(last) && isNegated) {
                break
            }
            words.removeLast(1 + negation)
        }
        if let first: String = words.first?.lowercased(), Self.drums.contains(first), found != .band {
            words.removeFirst()
            found = .drums
        }
        title = Self.title(from: words, in: name)
        song = words.map { word in word.lowercased() }.joined(separator: " ")
        part = found
    }

    /// Tells whether two names belong to the same song.
    static func areOfSameSong(_ first: String, _ second: String) -> Bool {
        let words: String = Self(first).song
        return first.lowercased() == second.lowercased() || !words.isEmpty && words == Self(second).song
    }

    /// Returns the number of words at the end that turn the next one around.
    private static func negationLength(at words: ArraySlice<Substring>) -> Int {
        negations
            .filter { phrase in words.suffix(phrase.count).map { word in word.lowercased() } == phrase }
            .map(\.count)
            .max() ?? 0
    }

    /// Splits a text at everything that is no letter and no digit.
    private static func words(of text: String) -> [Substring] {
        text.split { character in !character.isLetter && !character.isNumber }
    }

    /// Returns the part of a name with the given words, and with the signs around them that belong to them.
    private static func title(from words: [Substring], in name: String) -> String {
        guard let first: Substring = words.first, let last: Substring = words.last else {
            return ""
        }
        let all: [Substring] = Self.words(of: name)
        var start: String.Index = first.startIndex
        var end: String.Index = last.endIndex
        if all.first?.startIndex == start {
            start = name.startIndex
        }
        if all.last?.endIndex == end {
            end = name.endIndex
        } else {
            // The bracket of "Song (live) drums" belongs to the song.
            end = name[end...].prefix { character in ")]!?'".contains(character) }.endIndex
        }
        return closed(String(name[start..<end]))
    }

    /// Closes the bracket of a title such as "Song (short", which ended behind the words for the part.
    private static func closed(_ title: String) -> String {
        guard let last: Character = title.last(where: "()[]".contains) else {
            return title
        }
        return title + (last == "(" ? ")" : last == "[" ? "]" : "")
    }
}
