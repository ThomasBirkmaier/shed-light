public import struct Foundation.URL

/// What the app heard in the recordings that a drummer hands over for one song.
///
/// Recordings that share sound tell for sure what they hold. If no name says anything either, the one with the strokes
/// of the MIDI file most likely holds only the drums, and the one without them the song.
public struct HeardRecordings: Codable, Sendable {
    /// What the app heard in one recording.
    public struct Fact: Codable, Sendable {
        /// The second at which the strokes of the MIDI file start in the recording, or nothing without them.
        let strokesStart: Double?
        /// The length in seconds.
        let duration: Double

        /// Takes what the app heard.
        ///
        /// - Parameters:
        ///   - strokesStart: The second at which the strokes of the MIDI file start, or nothing without them.
        ///   - duration: The length in seconds.
        public init(strokesStart: Double?, duration: Double) {
            self.strokesStart = strokesStart
            self.duration = duration
        }
    }

    /// A recording in which another one sounds, too.
    public struct Pair: Hashable, Codable, Sendable {
        /// The recording that holds the other one.
        let whole: URL
        /// The other recording.
        let part: URL

        /// Takes two recordings.
        public init(whole: URL, part: URL) {
            self.whole = whole
            self.part = part
        }
    }

    /// The seconds between the strokes in the song and in its drums, which start at the same moment.
    private static let mostDelay: Double = 0.03

    /// The MIDI file and the recordings that the app has compared.
    let question: SoundQuestion
    /// What the app heard in each recording that it can read.
    let facts: [URL: Fact]
    /// The recordings in which another one sounds.
    let pairs: Set<Pair>

    /// Takes what the app heard.
    ///
    /// - Parameters:
    ///   - question: The MIDI file and the recordings that the app has compared.
    ///   - facts: What the app heard in each recording that it can read.
    ///   - pairs: The recordings in which another one sounds, with both directions for recordings that share sound
    ///     without a sign which one holds the other.
    public init(_ question: SoundQuestion, facts: [URL: Fact], pairs: Set<Pair>) {
        self.question = question
        self.facts = facts
        self.pairs = pairs
    }

    /// Returns what the app heard, with other places for the files.
    ///
    /// - Parameter places: The new places by the ones at which the app has read the files.
    /// - Returns: The same facts about the files at their new places.
    func moved(to places: [URL: URL]) -> Self {
        let place: (URL) -> URL = { file in places[file] ?? file }
        return Self(
            SoundQuestion(score: place(question.score), recordings: Set(question.recordings.map(place))),
            facts: Dictionary(facts.map { file, fact in (place(file), fact) }) { first, _ in first },
            pairs: Set(pairs.map { pair in Pair(whole: place(pair.whole), part: place(pair.part)) })
        )
    }

    /// Returns those of some recordings that belong to the song, and says what each one holds, as far as it is known.
    ///
    /// - Parameters:
    ///   - recordings: Recordings that the app has compared.
    ///   - own: Those that belong to the song in any case.
    /// - Returns: The recordings of the song in the same order.
    func members(among recordings: [ImportFile], own: [ImportFile]) -> [ImportFile] {
        let members: [ImportFile] = recordingsOfSong(among: recordings, own: own)
        return members.map { file in
            var heard: ImportFile = file
            heard.content = content(of: file, among: members)
            return heard
        }
    }

    /// Tells whether the strokes of the MIDI file sound in a recording.
    func hasStrokes(_ file: ImportFile) -> Bool { facts[file.url]?.strokesStart != nil }

    /// Says what a recording holds, or returns nothing if the app cannot know it.
    private func content(of file: ImportFile, among members: [ImportFile]) -> RecordingContent? {
        let others: [ImportFile] = members.filter { other in other != file }
        let wholes: [ImportFile] = others.filter { other in
            pairs.contains(Pair(whole: other.url, part: file.url))
        }
        let parts: [ImportFile] = others.filter { other in
            pairs.contains(Pair(whole: file.url, part: other.url))
        }
        guard wholes.isEmpty, parts.isEmpty else {
            guard hasStrokes(file) else {
                return wholes.contains(where: hasStrokes) ? .band : nil
            }
            guard parts.allSatisfy(hasStrokes), parts.allSatisfy(wholes.contains) else {
                return .everything
            }
            return wholes.allSatisfy(parts.contains) ? nil : partWithStrokes(file, of: wholes, among: others)
        }
        let isNamed: Bool = members.contains { other in PartName(other.name).part != nil }
        guard let other: ImportFile = others.first, others.count == 1, !isNamed, facts[file.url] != nil,
            facts[other.url] != nil, hasStrokes(other) != hasStrokes(file)
        else {
            return nil
        }
        return hasStrokes(file) ? .drums : .band
    }

    /// Says what a recording holds that is in other ones and in which the strokes sound, too.
    ///
    /// Most likely, it is the drums. But if the others play exactly on the beat, the strokes also seem to sound in the
    /// song without its drums, although mostly at another moment. If that does not help, a name that says the part
    /// counts, also that of another recording.
    private func partWithStrokes(
        _ file: ImportFile,
        of wholes: [ImportFile],
        among others: [ImportFile]
    ) -> RecordingContent? {
        let start: Double = facts[file.url]?.strokesStart ?? 0
        let isInTime: Bool = wholes.compactMap { whole in facts[whole.url]?.strokesStart }
            .allSatisfy { other in abs(other - start) <= Self.mostDelay }
        guard isInTime, PartName(file.name).part != .band else {
            return .band
        }
        let hasOtherDrums: Bool = others.contains { other in
            PartName(other.name).part == .drums && hasStrokes(other) && !wholes.contains(other)
        }
        return hasOtherDrums && PartName(file.name).part == nil ? .band : .drums
    }
}
