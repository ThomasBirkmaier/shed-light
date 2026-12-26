/// Everything that the app keeps about a song besides its files: the changes of the drummer and the progress.
public struct SongRecord: Hashable, Codable, Sendable {
    private struct Entry: Codable {
        let target: PracticeTarget
        let progress: TargetProgress
    }

    private enum CodingKeys: String, CodingKey {
        case audioOffset
        case drumMap
        case edits
        case progress
        case version
    }

    /// The version of the stored form.
    public static let version: Int = 1

    /// The record of a song that nobody has practised yet.
    public static let new: Self = .init(audioOffset: 0, drumMap: nil, edits: .unchanged, progress: [:])

    /// The second of the audio at which the song starts; it is negative if the audio starts later than the song.
    public var audioOffset: Double

    /// The map for the keys of the MIDI file, or nothing if the map of the library holds.
    public var drumMap: DrumMap?

    /// The changes of the drummer.
    public internal(set) var edits: SongEdits

    /// The progress of each target that has one.
    public private(set) var progress: [PracticeTarget: TargetProgress]

    /// Creates a record.
    init(
        audioOffset: Double,
        drumMap: DrumMap?,
        edits: SongEdits,
        progress: [PracticeTarget: TargetProgress]
    ) {
        self.audioOffset = audioOffset
        self.drumMap = drumMap
        self.edits = edits
        self.progress = progress
    }

    /// Reads a stored record.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let storedVersion: Int = try container.decode(Int.self, forKey: .version)
        guard storedVersion <= Self.version else {
            throw StoredDataError.newerVersion(storedVersion)
        }
        let entries: [Entry] = try container.decode([Entry].self, forKey: .progress)
        self.init(
            audioOffset: try container.decode(Double.self, forKey: .audioOffset),
            drumMap: try container.decodeIfPresent(DrumMap.self, forKey: .drumMap),
            edits: try container.decode(SongEdits.self, forKey: .edits),
            progress: Dictionary(entries.map { entry in (entry.target, entry.progress) }) { _, last in last }
        )
    }

    /// Writes the record with its version.
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.version, forKey: .version)
        try container.encode(audioOffset, forKey: .audioOffset)
        try container.encodeIfPresent(drumMap, forKey: .drumMap)
        try container.encode(edits, forKey: .edits)
        try container.encode(
            progress.map { target, progress in Entry(target: target, progress: progress) },
            forKey: .progress
        )
    }

    /// Returns the highest tempo that the drummer confirmed for a place, alone or within its riff, or 0.
    public func best(for spot: Spot) -> Int {
        max(bestAlone(for: spot), best(for: .riff(spot: spot.id)))
    }

    /// Returns the highest tempo that the drummer confirmed for a place on its own, or 0.
    ///
    /// The tempo of a fill with nearly the same strokes counts as well.
    func bestAlone(for spot: Spot) -> Int {
        spot.group.map { place in best(for: .fill(spot: place)) }.max() ?? 0
    }

    /// Returns the highest tempo that the drummer confirmed for a target, or 0.
    public func best(for target: PracticeTarget) -> Int { progress[target]?.best ?? 0 }

    /// Remembers the tempo at which a target plays next.
    mutating func setTempo(_ tempo: Int, for target: PracticeTarget) {
        progress[target] = TargetProgress(tempo: tempo, best: progress[target]?.best)
    }

    /// Gives each fill the progress of those with nearly the same strokes.
    ///
    /// So a fill that a new export brings keeps the progress even if a later one lacks the fills that had it before.
    mutating func shareProgress(in song: Song) {
        for spot: Spot in song.spots where spot.group.count > 1 {
            let targets: [PracticeTarget] = spot.group.map(PracticeTarget.fill)
            let best: Int = bestAlone(for: spot)
            let tempo: Int? = targets.compactMap { target in progress[target]?.tempo }.first
            for target: PracticeTarget in targets where best > 0 || tempo != nil {
                progress[target] = TargetProgress(
                    tempo: progress[target]?.tempo ?? tempo,
                    best: best > 0 ? best : nil
                )
            }
        }
    }

    /// Drops the progress of a target.
    mutating func forget(_ target: PracticeTarget) {
        progress[target] = nil
    }

    /// Remembers that the drummer confirmed a tempo, unless a higher one is known.
    mutating func confirm(_ tempo: Int, for target: PracticeTarget) {
        progress[target] = TargetProgress(
            tempo: progress[target]?.tempo,
            best: max(best(for: target), tempo)
        )
    }
}
