/// Everything that the app keeps about a song besides its files: the changes of the drummer and the tempo.
public struct SongRecord: Hashable, Codable, Sendable {
    private enum CodingKeys: String, CodingKey {
        case audioOffset
        case drumMap
        case edits
        case otherTempoRatio
        case placement
        case tempoRatio
        case version
    }

    /// The version of the stored form.
    ///
    /// Version 1 had a tempo and a best tempo for each place instead of one tempo for the song. Up to version 2, the
    /// song started with the MIDI file.
    public static let version: Int = 3

    /// The record of a song that nobody has practised yet.
    public static let new: Self = .init(placement: .unmeasured, drumMap: nil, edits: .unchanged)

    /// The place of the MIDI file in the recording.
    public internal(set) var placement: SongPlacement

    /// The map for the keys of the MIDI file, or nothing if the map of the library holds.
    public var drumMap: DrumMap?

    /// The changes of the drummer.
    public internal(set) var edits: SongEdits

    /// The ratio of the tempo to the original one.
    public private(set) var tempoRatio: Double = Tempo.original

    /// The last ratio besides the one of the original tempo, or nothing if the drummer has chosen none.
    private(set) var otherTempoRatio: Double?

    /// Creates a record of a song at its original tempo.
    init(placement: SongPlacement, drumMap: DrumMap?, edits: SongEdits) {
        self.placement = placement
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
            placement: try container.decodeIfPresent(SongPlacement.self, forKey: .placement)
                ?? .init(
                    oldOffset: container.decode(Double.self, forKey: .audioOffset),
                    codingPath: decoder.codingPath
                ),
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
        try container.encode(placement, forKey: .placement)
        try container.encodeIfPresent(drumMap, forKey: .drumMap)
        try container.encode(edits, forKey: .edits)
        try container.encode(tempoRatio, forKey: .tempoRatio)
        try container.encodeIfPresent(otherTempoRatio, forKey: .otherTempoRatio)
    }

    /// Takes the place of the next version of a song.
    ///
    /// - Parameters:
    ///   - song: The next version.
    ///   - last: The version to which the record belongs.
    public mutating func follow(_ song: Song, after last: Song) {
        guard song.file != last.file, placement.isKnown else {
            move(with: song)
            return
        }
        edits = FileChange(from: last, to: song).kept(edits)
        placement = song.placement
    }

    /// Takes the place of a song that comes from another MIDI file than before.
    ///
    /// The new file has the strokes at the same places of the recording as the old one, so the changes of the drummer
    /// stay there. If the place of the old file is not known, they go with the strokes.
    public mutating func replaceFile(with song: Song) {
        guard placement.isKnown else {
            move(with: song)
            return
        }
        edits = FileChange(from: placement, to: song).kept(edits)
        placement = song.placement
    }

    /// Takes the new place of a song that comes from the same MIDI file as before.
    ///
    /// The changes of the drummer go with the strokes.
    public mutating func move(with song: Song) {
        edits = PlacementChange(from: placement, to: song.placement, of: song.file).moved(edits)
        placement = song.placement
    }

    /// Remembers the tempo at which the song plays from now on.
    mutating func setTempoRatio(_ ratio: Double) {
        tempoRatio = ratio
        if ratio != Tempo.original {
            otherTempoRatio = ratio
        }
    }
}
