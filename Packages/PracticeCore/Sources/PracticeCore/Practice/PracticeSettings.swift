/// How the drummer wants to practise; the settings hold for every song.
public struct PracticeSettings: Hashable, Codable, Sendable {
    /// The settings that only an older version stored.
    private enum OldKeys: String, CodingKey {
        /// Tells whether the whole song starts again at its end.
        case repeatsSong
    }

    /// The settings of a new installation.
    public static let standard: Self = .init()

    /// The numbers of bars that the app can count in.
    public static let supportedCountInBars: ClosedRange<Int> = 0...2

    /// The number of bars that the app counts in when the drummer starts to play.
    public var countInBars: Int = 0

    /// What plays after the end of the whole song.
    public var repetition: Repetition = .off

    /// Tells whether practising a section leaves out long rests.
    public var skipsRests: Bool = true

    /// Tells whether the app plays all songs at the same loudness, unless the drummer chose a gain for one.
    public var matchesLoudness: Bool = true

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
        try read(.countInBars, into: &countInBars)
        try read(.repetition, into: &repetition)
        try read(.skipsRests, into: &skipsRests)
        try read(.matchesLoudness, into: &matchesLoudness)
        try read(.notation, into: &notation)
        try read(.announcement, into: &announcement)
    }
}
