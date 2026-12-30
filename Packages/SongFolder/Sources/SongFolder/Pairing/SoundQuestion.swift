public import struct Foundation.URL

/// Recordings of which the app should find out by listening what they hold.
public struct SoundQuestion: Equatable, Codable, Sendable {
    /// The MIDI file of the song.
    public let score: URL
    /// The recordings.
    public let recordings: Set<URL>

    /// Asks for a song.
    ///
    /// - Parameters:
    ///   - score: The MIDI file.
    ///   - recordings: The recordings that can belong to it.
    public init(score: URL, recordings: Set<URL>) {
        self.score = score
        self.recordings = recordings
    }

    /// Tells whether an answer to another question also answers this one.
    func isPart(of other: Self) -> Bool { score == other.score && recordings.isSubset(of: other.recordings) }
}
