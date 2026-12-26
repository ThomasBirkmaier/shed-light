/// How the drummer wants to practise; the settings hold for every song.
public struct PracticeSettings: Hashable, Codable, Sendable {
    /// The settings that only an older version stored.
    private enum OldKeys: String, CodingKey {
        /// Tells whether the whole song starts again at its end.
        case repeatsSong
    }

    /// The settings of a new installation.
    public static let standard: Self = .init()

    /// The numbers of bars that can lead into a fill.
    public static let supportedLeadBars: ClosedRange<Int> = 0...mostBars

    /// The numbers of bars that can follow a fill.
    public static let supportedTailBars: ClosedRange<Int> = 0...mostBars

    /// The numbers of bars that the app can count in.
    public static let supportedCountInBars: ClosedRange<Int> = 0...2

    private static let mostBars: Int = 8

    /// The number of bars before a fill that its loop starts with.
    public var leadBars: Int = 1

    /// The number of bars after a fill that its loop ends with.
    public var tailBars: Int = 1

    /// The number of bars that the app counts in when the drummer starts to play.
    public var countInBars: Int = 0

    /// What plays after the end of the whole song.
    public var repetition: Repetition = .off

    /// Tells whether practising a section leaves out long rests.
    public var skipsRests: Bool = true

    /// How much help the notes give.
    public var notation: NotationAid = .everything

    /// How the click announces the next section.
    public var announcement: SectionAnnouncement = .asWritten

    private init() {
        // Every property has its standard value.
    }

    /// Reads stored settings; one that an older version of the app did not know keeps its standard value.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        func read<Value: Decodable>(_ key: CodingKeys, into value: inout Value) throws {
            value = try container.decodeIfPresent(Value.self, forKey: key) ?? value
        }
        let old: KeyedDecodingContainer<OldKeys> = try decoder.container(keyedBy: OldKeys.self)
        repetition = try old.decodeIfPresent(Bool.self, forKey: .repeatsSong) == true ? .song : .off
        try read(.leadBars, into: &leadBars)
        try read(.tailBars, into: &tailBars)
        try read(.countInBars, into: &countInBars)
        try read(.repetition, into: &repetition)
        try read(.skipsRests, into: &skipsRests)
        try read(.notation, into: &notation)
        try read(.announcement, into: &announcement)
    }
}
