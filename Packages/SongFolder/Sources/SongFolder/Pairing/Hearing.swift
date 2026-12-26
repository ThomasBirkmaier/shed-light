public import struct Foundation.URL

/// Knows what the app heard so far, and collects what it should still listen to.
public struct Hearing: Sendable {
    /// The largest number of recordings that the app compares for one song, because it needs time and memory for each.
    ///
    /// It is enough for the song, the song without its drums and the drums, each with a click and without it.
    public static let mostRecordings: Int = 6

    /// What the app heard.
    private let heard: [HeardRecordings]
    /// What the app does not know yet and should listen to.
    public private(set) var questions: [SoundQuestion] = []

    /// Takes what the app heard so far.
    public init(_ heard: [HeardRecordings]) {
        self.heard = heard
    }

    /// Returns those of some recordings that belong to a song, and says what each one holds, as far as it is known.
    ///
    /// - Parameters:
    ///   - score: The place of the MIDI file.
    ///   - recordings: The recordings that can belong to the song.
    ///   - own: Those that belong to the song in any case.
    /// - Returns: The recordings of the song; all of them as long as the app has not listened to them.
    public mutating func members(
        of score: URL,
        among recordings: [ImportFile],
        own: [ImportFile]
    ) -> [ImportFile] {
        guard recordings.count > 1, recordings.count <= Self.mostRecordings else {
            return recordings
        }
        let question: SoundQuestion = .init(score: score, recordings: Set(recordings.map(\.url)))
        guard let known: HeardRecordings = heard.last(where: { known in question.isPart(of: known.question) })
        else {
            questions.removeAll { other in other.isPart(of: question) }
            questions.append(question)
            return recordings
        }
        return known.members(among: recordings, own: own)
    }
}
