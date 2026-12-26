/// What a list of songs shows about a song without opening it.
public struct SongSummary: Hashable, Codable, Sendable {
    /// The length of the song in seconds.
    public let duration: Double

    /// The number of fills in the list of the song.
    public let fillCount: Int

    /// Creates the summary of a song.
    public init(of song: Song) {
        duration = song.duration
        fillCount = song.spots.count
    }
}
