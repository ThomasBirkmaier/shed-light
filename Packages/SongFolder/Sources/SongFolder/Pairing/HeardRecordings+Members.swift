/// Finds out which of some recordings belong to the song of the MIDI file.
extension HeardRecordings {
    /// The seconds between the ends of two recordings that a music program made of the same song.
    private static let sameLength: Double = 0.5
    /// The seconds that they can differ if one of them fades away, which also happens for two different songs.
    private static let similarLength: Double = 5

    /// Returns the recordings of the song: the sure ones, and those that belong to one of them.
    ///
    /// - Parameters:
    ///   - recordings: Recordings that the app has compared.
    ///   - own: Those that belong to the song in any case.
    /// - Returns: The recordings of the song in the same order; all that the app can read if none is sure.
    func recordingsOfSong(among recordings: [ImportFile], own: [ImportFile]) -> [ImportFile] {
        let possible: [ImportFile] = recordings.filter { file in
            own.contains(file) || facts[file.url] != nil
        }
        let sure: [ImportFile] = possible.filter { file in own.contains(file) || hasStrokes(file) }
        guard !sure.isEmpty else {
            return possible
        }
        let hasSong: Bool = own.contains { file in
            let name: PartName = .init(file.name)
            return !name.song.isEmpty && name.part != .drums
        }
        let others: [ImportFile] = possible.filter { file in !sure.contains(file) }
        let isPair: Bool = sure.count == 1 && others.count == 1
        return possible.filter { file in
            let isSimilarEnough: Bool = !hasSong || PartName(file.name).song.isEmpty
            return sure.contains { other in
                other == file || shareSound(file, other)
                    || PartName.areOfSameSong(file.name, other.name)
                    || hasLength(of: other, file, orSimilar: isSimilarEnough)
                    || isPair && isPartner(file, of: other, own: own)
            }
        }
    }

    /// Tells whether two recordings have a common sound.
    private func shareSound(_ one: ImportFile, _ other: ImportFile) -> Bool {
        pairs.contains(Pair(whole: one.url, part: other.url))
            || pairs.contains(Pair(whole: other.url, part: one.url))
    }

    /// Tells whether a recording ends together with one in which the strokes of the MIDI file sound.
    private func hasLength(
        of other: ImportFile,
        _ file: ImportFile,
        orSimilar isSimilarEnough: Bool
    ) -> Bool {
        guard hasStrokes(other), let fact: Fact = facts[file.url], let otherFact: Fact = facts[other.url]
        else {
            return false
        }
        let most: Double = isSimilarEnough ? Self.similarLength : Self.sameLength
        return abs(fact.duration - otherFact.duration) <= most
    }

    /// Tells whether the names say that one recording holds the song and another one its drums.
    private func isPartner(_ file: ImportFile, of other: ImportFile, own: [ImportFile]) -> Bool {
        let name: PartName = .init(file.name)
        let otherName: PartName = .init(other.name)
        // Drums with the name of the MIDI file have a song already, which the name of the other one must say, too.
        let isOpen: Bool = !own.contains(other) || otherName.song.isEmpty || name.song.isEmpty
        return isOpen && name.part != .drums && (name.part == .band || otherName.part == .drums)
    }
}
