/// How the drummer wants to practise; the settings hold for every song.
public struct PracticeSettings: Hashable, Codable, Sendable {
    /// The settings of a new installation.
    public static let standard: Self = .init()

    /// The numbers of bars that can lead into a place.
    public static let supportedLeadBars: ClosedRange<Int> = 0...mostBars

    /// The numbers of bars that can follow a place.
    public static let supportedTailBars: ClosedRange<Int> = 0...mostBars

    private static let mostBars: Int = 8

    /// The number of bars before a place that its loop starts with.
    public var leadBars: Int = 1

    /// The number of bars after a place that its loop ends with.
    ///
    /// Without such a bar, a section with a fill at its end does not play into the next section either.
    public var tailBars: Int = 1

    /// When the app counts in.
    public var countIn: CountInRule = .onChange

    /// What the app does on its own after four rounds.
    public var automation: LoopAutomation = .off

    /// Tells whether the whole song starts again when it ends.
    public var repeatsSong: Bool = false

    /// Tells whether practising a section leaves out long rests.
    public var skipsRests: Bool = true

    /// Whether the app plays the drums along.
    public var drums: DrumPlayback = .always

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
        try read(.leadBars, into: &leadBars)
        try read(.tailBars, into: &tailBars)
        try read(.countIn, into: &countIn)
        try read(.automation, into: &automation)
        try read(.repeatsSong, into: &repeatsSong)
        try read(.skipsRests, into: &skipsRests)
        try read(.drums, into: &drums)
        try read(.notation, into: &notation)
        try read(.announcement, into: &announcement)
    }
}
