/// How the drummer wants to practise; the settings hold for every song.
public struct PracticeSettings: Hashable, Codable, Sendable {
    /// The settings that only an older version stored.
    private enum OldKeys: String, CodingKey {
        /// Tells whether the whole song starts again at its end.
        case repeatsSong
    }

    /// The settings of a new installation.
    public static let standard: Self = .init()

    /// Lets a decoder with the value `true` for this key skip each setting that the app cannot read.
    public static let skipsUnreadable: CodingUserInfoKey? = .init(rawValue: "skipsUnreadable")

    /// The numbers of bars that the app can count in.
    public static let supportedCountInBars: ClosedRange<Int> = 0...2

    /// The number of bars that the app counts in when the drummer starts to play.
    public var countInBars: Int = 0

    /// What plays after the end of the whole song.
    public var repetition: Repetition = .off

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
        repetition = try decoder.setting(OldKeys.repeatsSong, or: false) ? .song : .off
        countInBars = try decoder.setting(CodingKeys.countInBars, or: countInBars)
        repetition = try decoder.setting(CodingKeys.repetition, or: repetition)
        matchesLoudness = try decoder.setting(CodingKeys.matchesLoudness, or: matchesLoudness)
        notation = try decoder.setting(CodingKeys.notation, or: notation)
        announcement = try decoder.setting(CodingKeys.announcement, or: announcement)
    }
}
