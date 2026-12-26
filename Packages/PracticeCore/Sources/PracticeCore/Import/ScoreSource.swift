/// What the import noticed in the file of a score.
public struct ScoreSource: Hashable, Sendable {
    /// The source of a score that comes from no file.
    public static let unknown: Self = .init()

    /// The number of parts of the file that hold strokes; a part is one channel of one track.
    public let partCount: Int

    /// The number of those parts that the score takes its strokes from.
    public let drumPartCount: Int

    /// The number of strokes on each key that the score uses.
    public let keys: [UInt8: Int]

    /// The number of strokes on each key that has no instrument.
    public let unknownKeys: [UInt8: Int]

    /// Tells whether the file names a tempo at its start.
    public let namesTempo: Bool

    /// Tells whether the file names a time signature at its start.
    public let namesTimeSignature: Bool

    /// Creates the source of a score.
    init(
        partCount: Int,
        drumPartCount: Int,
        keys: [UInt8: Int],
        unknownKeys: [UInt8: Int],
        namesTempo: Bool,
        namesTimeSignature: Bool
    ) {
        self.partCount = partCount
        self.drumPartCount = drumPartCount
        self.keys = keys
        self.unknownKeys = unknownKeys
        self.namesTempo = namesTempo
        self.namesTimeSignature = namesTimeSignature
    }

    private init() {
        self.init(
            partCount: 0,
            drumPartCount: 0,
            keys: [:],
            unknownKeys: [:],
            namesTempo: true,
            namesTimeSignature: true
        )
    }
}
