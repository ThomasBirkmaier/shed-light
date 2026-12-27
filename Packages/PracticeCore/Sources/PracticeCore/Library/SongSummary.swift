/// What a list of songs shows about a song without opening it.
public struct SongSummary: Hashable, Codable, Sendable {
    /// The length of the song in seconds.
    public let duration: Double

    /// The length of the recording in seconds, or nothing if the app has not measured it yet.
    public let recordingDuration: Double?

    /// The number of fills in the list of the song.
    public let fillCount: Int

    /// Tells whether only the drummer can say if the strokes lie right in the recording.
    ///
    /// A comparison did not find them, or is not sure about their place.
    public let needsCheck: Bool

    /// Creates the summary of a song.
    public init(of song: Song) {
        duration = song.duration
        recordingDuration = song.audioDuration
        fillCount = song.spots.count
        needsCheck = [.notFound, .unsure].contains(song.placement.source)
    }

    /// Reads a stored summary.
    ///
    /// Older versions did not store the length of the recording or whether the drummer must check a song.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        duration = try container.decode(Double.self, forKey: .duration)
        recordingDuration = try container.decodeIfPresent(Double.self, forKey: .recordingDuration)
        fillCount = try container.decode(Int.self, forKey: .fillCount)
        needsCheck = try container.decodeIfPresent(Bool.self, forKey: .needsCheck) ?? false
    }
}
