/// The state of practising one song.
///
/// The session plays nothing itself. It handles what the drummer and the player do, and says what to play: `round`
/// now and `nextRound` after it. The player switches to the next round on its own, so that no gap opens, and reports
/// it with `finishRound`. Report that before any action that comes after the switch.
public struct PracticeSession: Hashable, Sendable {
    /// The number of rounds after which the automation acts.
    public static let roundsPerStep: Int = 4

    /// The number of bars before a place at which the whole song goes on when the drummer leaves its loop.
    static let approachBars: Int = 4

    /// The number of bars after a place during which the button still offers to practise it.
    static let recentBars: Int = 4

    /// The song with the changes of the drummer.
    public internal(set) var song: Song

    /// The changes and the progress of the drummer; the app stores them.
    public internal(set) var record: SongRecord

    /// How the drummer wants to practise; the app stores it.
    public internal(set) var settings: PracticeSettings

    /// How much of the song the drummer practises at once.
    public internal(set) var stage: PracticeStage = .song

    /// The index of the chosen section.
    ///
    /// In the whole song it follows the music.
    public internal(set) var sectionIndex: Int = 0

    /// Tells whether the player plays.
    public internal(set) var isPlaying: Bool = false

    /// The last place that the player reached, or where it starts next.
    public internal(set) var position: Position = .zero

    /// The step that starts with the next round, or nothing if the round repeats.
    public internal(set) var queuedStep: PracticeStep?

    /// The round that plays now, or the one that plays next if nothing plays.
    public internal(set) var round: Round

    /// The number of rounds that the player finished since the loop or its tempo changed.
    public internal(set) var finishedRounds: Int = 0

    /// Tells whether it is the turn of a round without drums, if they alternate.
    var isSilentTurn: Bool = false

    /// Tells whether the round started at another tempo, so that it does not count for the automation.
    var isRoundPartial: Bool = false

    /// The index of the chosen place.
    ///
    /// In a section and in the whole song it follows the music.
    var spotIndex: Int = 0

    /// Starts to practise a song as a whole.
    public init(song: Song, record: SongRecord, settings: PracticeSettings) {
        self.song = song.edits == record.edits ? song : song.with(edits: record.edits)
        self.record = record
        self.settings = settings
        self.record.shareProgress(in: self.song)
        round = Round(
            ranges: [],
            tempo: Tempo.original,
            countInBeats: 0,
            playsDrums: true,
            repeats: false
        )
        _ = enter(at: .zero)
    }

    // Each action has one simple branch; a split would only spread the list over several places.
    // swiftlint:disable cyclomatic_complexity
    /// Handles something that happened and says what the player must do.
    public mutating func handle(_ action: PracticeAction) -> PlaybackEffect {
        switch action {
        case .addLoop(let range):
            addLoop(range)

        case .addSectionStart(let position, let name):
            addSectionStart(at: position, name: name)

        case .confirm:
            confirm()

        case .finishRound:
            finishRound()

        case .goTo(let position):
            goTo(position)

        case .reach(let position):
            reach(position)

        case .removeSectionStart(let index):
            removeSectionStart(at: index)

        case .removeSpot(let spot):
            removeSpot(spot)

        case .replaceLoop(let loop, let range):
            replaceLoop(loop, with: range)

        case .restoreSpots:
            restoreSpots()

        case .selectSection(let index):
            selectSection(index)

        case .selectSpot(let spot):
            selectSpot(spot)

        case .setSettings(let settings):
            setSettings(settings)

        case .setStage(let stage):
            setStage(stage)

        case .setTempo(let tempo):
            setTempo(tempo)

        case .skip(let count):
            skip(count)

        case .stepTempo(let count):
            setTempo(steppedTempo(by: count))

        case .togglePlayback:
            togglePlayback()
        }
    }
    // swiftlint:enable cyclomatic_complexity
}
