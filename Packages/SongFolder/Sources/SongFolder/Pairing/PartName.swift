/// Reads the name of a file: the song that it belongs to and the part of the song that it holds.
///
/// Music programs and drummers write the part before or after the name of the song, such as "Song Drums".
public struct PartName: Hashable, Sendable {
    /// The words for a recording of the drums alone.
    private static let drums: Set<String> = ["drum", "drums"]
    /// The words for a click, which a recording should do without.
    private static let click: Set<String> = ["click", "klick", "metronome"]
    /// The words that turn the one after them around, as in "Song without drums".
    private static let negations: Set<[String]> = [
        ["minus"], ["no"], ["ohne"], ["w", "o"], ["without"], ["wo"]
    ]
    /// The words and the signs between two things that a recording does without, as in "Song without click & drums".
    ///
    /// The iPhone writes a colon for a slash in the name of a file.
    private static let conjunctions: Set<String> = ["and", "oder", "or", "und"]
    private static let conjunctionSigns: Set<Character> = ["&", "+", "/", ":"]
    /// The words that make a recording of everything out of the one after them, as in "Song with drums".
    private static let additions: Set<[String]> = [
        ["incl"], ["including"], ["inkl"], ["mit"], ["w"], ["with"]
    ]
    /// The words for a recording of all others.
    private static let band: Set<String> = ["backing", "band", "instrumental", "playback"]

    /// The name of the song as the file writes it, or nothing if the name says only the part.
    public let title: String
    /// The words of the title in small letters.
    public let song: String
    /// The part, or nothing if the name does not say it.
    public let part: RecordingPart?

    /// What two names of the same song have in common, also if both say only the part.
    let songKey: String
    /// Tells whether the name starts with the drums, which can also be the title of the song.
    let startsWithDrums: Bool

    /// Reads a name without its extension.
    public init(_ name: String) {
        var words: [Substring] = Self.words(of: name)
        startsWithDrums = words.first.map { word in Self.drums.contains(word.lowercased()) } == true
        var found: RecordingPart?
        // A name can say more than one thing, as in "Song without click without drums".
        while let last: String = words.last?.lowercased() {
            if let list: (count: Int, hasDrums: Bool) = Self.negatedList(at: words, in: name) {
                found = found ?? (list.hasDrums ? .band : nil)
                words.removeLast(list.count)
                continue
            }
            let negation: Int = Self.length(of: Self.negations, at: words.dropLast())
            let isNegated: Bool = negation > 0
            let addition: Int = Self.length(of: Self.additions, at: words.dropLast())
            if Self.drums.contains(last), addition > 0 {
                words.removeLast(addition)
            } else if Self.drums.contains(last) {
                found = found ?? (isNegated ? .band : .drums)
            } else if Self.band.contains(last), !isNegated {
                found = found ?? .band
            } else if !(Self.click.contains(last) && isNegated) {
                break
            }
            words.removeLast(1 + negation)
        }
        if found == nil, startsWithDrums, Self.isFirstWordApart(words, in: name) {
            words.removeFirst()
            found = .drums
        }
        title = Self.title(from: words, in: name)
        song = words.map { word in word.lowercased() }.joined(separator: " ")
        songKey = song.isEmpty ? "/\(name.lowercased())" : song
        part = found
    }

    /// Tells whether two names belong to the same song.
    public static func areOfSameSong(_ first: String, _ second: String) -> Bool {
        Self(first).songKey == Self(second).songKey
    }

    /// Finds several things at the end that a recording does without, as in "Song without click and drums".
    ///
    /// - Parameters:
    ///   - words: The words of the name so far.
    ///   - name: The name.
    /// - Returns: The number of words from the negation on, and whether the drums are among the things; nothing
    ///   without such a list.
    private static func negatedList(at words: [Substring], in name: String) -> (count: Int, hasDrums: Bool)? {
        guard var first: Substring = words.last, isMissingThing(first) else {
            return nil
        }
        var hasDrums: Bool = drums.contains(first.lowercased())
        var others: ArraySlice<Substring> = words.dropLast()
        while let thing: Substring = thing(joinedTo: first, at: others, in: name) {
            hasDrums = hasDrums || drums.contains(thing.lowercased())
            others = others.prefix { word in word.startIndex < thing.startIndex }
            first = thing
        }
        let negation: Int = length(of: negations, at: others)
        let isList: Bool = first.startIndex != words.last?.startIndex
        return isList && negation > 0 ? (words.count - others.count + negation, hasDrums) : nil
    }

    /// Finds the thing that a conjunction joins to the next one, as the click in "click and drums".
    private static func thing(
        joinedTo next: Substring,
        at words: ArraySlice<Substring>,
        in name: String
    ) -> Substring? {
        let hasWord: Bool = words.last.map { word in conjunctions.contains(word.lowercased()) } == true
        guard let thing: Substring = words.dropLast(hasWord ? 1 : 0).last, isMissingThing(thing) else {
            return nil
        }
        let signs: Substring = name[thing.endIndex..<next.startIndex]
        // In "Song (no click) & drums", only the click is missing.
        let isClosed: Bool = signs.contains { character in ")]".contains(character) }
        return !isClosed && (hasWord || signs.contains(where: conjunctionSigns.contains)) ? thing : nil
    }

    /// Tells whether a word names something that a recording can do without.
    private static func isMissingThing(_ word: Substring) -> Bool {
        drums.contains(word.lowercased()) || click.contains(word.lowercased())
    }

    /// Returns the number of words at the end that are one of some phrases.
    private static func length(of phrases: Set<[String]>, at words: ArraySlice<Substring>) -> Int {
        let ends: [[String]] = phrases.filter { phrase in
            words.suffix(phrase.count).map { word in word.lowercased() } == phrase
        }
        return ends.map(\.count).max() ?? 0
    }

    /// Tells whether a sign follows the first word, as in "Drums - Song", and not only a space as in "Drums of War".
    private static func isFirstWordApart(_ words: [Substring], in name: String) -> Bool {
        guard let first: Substring = words.first, let next: Substring = words.dropFirst().first else {
            return false
        }
        return !name[first.endIndex..<next.startIndex].allSatisfy(\.isWhitespace)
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
