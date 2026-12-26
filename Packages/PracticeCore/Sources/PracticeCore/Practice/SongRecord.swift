/// Everything that the app keeps about a song besides its files: the changes of the drummer and the tempo.
public struct SongRecord: Hashable, Codable, Sendable {
    private enum CodingKeys: String, CodingKey {
        case audioOffset
        case drumMap
        case edits
        case otherTempoRatio
        case tempoRatio
        case version
    }

    /// The version of the stored form.
    ///
    /// Version 1 had a tempo and a best tempo for each place instead of one tempo for the song.
    public static let version: Int = 2

    /// The record of a song that nobody has practised yet.
    public static let new: Self = .init(audioOffset: 0, drumMap: nil, edits: .unchanged)

    /// The second of the audio at which the song starts; it is negative if the audio starts later than the song.
    public var audioOffset: Double

    /// The map for the keys of the MIDI file, or nothing if the map of the library holds.
    public var drumMap: DrumMap?

    /// The changes of the drummer.
    public internal(set) var edits: SongEdits

    /// The ratio of the tempo to the original one.
    public private(set) var tempoRatio: Double = Tempo.original

    /// The last ratio besides the one of the original tempo, or nothing if the drummer has chosen none.
    private(set) var otherTempoRatio: Double?

    /// Creates a record of a song at its original tempo.
    init(audioOffset: Double, drumMap: DrumMap?, edits: SongEdits) {
        self.audioOffset = audioOffset
        self.drumMap = drumMap
        self.edits = edits
    }

    /// Reads a stored record and refuses a tempo that the app cannot play.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let storedVersion: Int = try container.decode(Int.self, forKey: .version)
        guard storedVersion <= Self.version else {
            throw StoredDataError.newerVersion(storedVersion)
        }
        self.init(
            audioOffset: try container.decode(Double.self, forKey: .audioOffset),
            drumMap: try container.decodeIfPresent(DrumMap.self, forKey: .drumMap),
            edits: try container.decode(SongEdits.self, forKey: .edits)
        )
        tempoRatio = try container.decodeIfPresent(Double.self, forKey: .tempoRatio) ?? Tempo.original
        otherTempoRatio = try container.decodeIfPresent(Double.self, forKey: .otherTempoRatio)
        for ratio: Double in [tempoRatio, otherTempoRatio].compactMap(\.self)
        where !Tempo.supportedRatios.contains(ratio) {
            throw DecodingError.dataCorrupted(
                .init(
                    codingPath: decoder.codingPath,
                    debugDescription: "The app cannot play at \(ratio) times the original tempo."
                )
            )
        }
    }

    /// Writes the record with its version.
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.version, forKey: .version)
        try container.encode(audioOffset, forKey: .audioOffset)
        try container.encodeIfPresent(drumMap, forKey: .drumMap)
        try container.encode(edits, forKey: .edits)
        try container.encode(tempoRatio, forKey: .tempoRatio)
        try container.encodeIfPresent(otherTempoRatio, forKey: .otherTempoRatio)
    }

    /// Remembers the tempo at which the song plays from now on.
    mutating func setTempoRatio(_ ratio: Double) {
        tempoRatio = ratio
        if ratio != Tempo.original {
            otherTempoRatio = ratio
        }
    }
}
