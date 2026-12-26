/// What a list of songs shows about a song without opening it.
public struct SongSummary: Hashable, Codable, Sendable {
    /// The length of the song in seconds.
    public let duration: Double

    /// The number of fills in the list of the song.
    public let fillCount: Int

    /// How far the drummer has come with the fills, from 0 to 100 percent.
    public let progress: Int

    /// Creates the summary of a song.
    ///
    /// The progress is the average of the highest confirmed tempos of all fills, where none counts above the original
    /// tempo.
    public init(of song: Song, record: SongRecord) {
        let fills: [Spot] = song.spots.filter { spot in spot.kind == .fill }
        let sum: Int = fills.map { fill in min(record.best(for: fill), Tempo.original) }.reduce(0, +)
        duration = song.duration
        fillCount = fills.count
        progress = fills.isEmpty ? 0 : sum / fills.count
    }
}
