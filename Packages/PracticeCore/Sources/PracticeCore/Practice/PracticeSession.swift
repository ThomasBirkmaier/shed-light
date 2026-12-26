/// The state of practising one song.
///
/// The session plays nothing itself. It handles what the drummer and the player do, and says what to play: `round`
/// now and `nextRound` after it. The player switches to the next round on its own, so that no gap opens, and reports
/// it with `finishRound`. Report that before any action that comes after the switch, and report the place that the
/// drummer hears with `reach` before any action that can change what repeats.
public struct PracticeSession: Hashable, Sendable {
    /// The song with the changes of the drummer.
    public internal(set) var song: Song

    /// The changes and the tempo of the drummer; the app stores them.
    public internal(set) var record: SongRecord

    /// How the drummer wants to practise; the app stores it.
    public internal(set) var settings: PracticeSettings

    /// How much of the song repeats.
    public internal(set) var stage: PracticeStage = .song

    /// The index of the section that repeats or that holds the place that repeats.
    ///
    /// In the whole song it follows the music.
    public internal(set) var sectionIndex: Int = 0

    /// The indices of the practice bars that the drummer marked last, or nothing if there are none.
    ///
    /// They go on or back with the drummer, and are gone when the drummer chooses a fill.
    public internal(set) var ownBars: Range<Int>?

    /// Tells whether the player plays.
    public internal(set) var isPlaying: Bool = false

    /// The last place that the player reached, or where the music goes on next.
    public internal(set) var position: Position = .zero

    /// The round that plays now, or the one that plays next if nothing plays.
    public internal(set) var round: Round

    /// The index of the fill that repeats, or that played last.
    ///
    /// Unless a fill repeats, it follows the music.
    var spotIndex: Int = 0

    /// Tells whether the player has started to count in and has not reached a place of the song since.
    var isCountingIn: Bool = false

    /// Starts to practise a song as a whole.
    public init(song: Song, record: SongRecord, settings: PracticeSettings) {
        let isUpToDate: Bool = song.edits == record.edits && song.placement == record.placement
        self.song = isUpToDate ? song : song.with(edits: record.edits, placement: record.placement)
        self.record = record
        self.settings = settings
        round = Round(ranges: [], start: .zero, tempoRatio: Tempo.original, countInBeats: 0)
        _ = start(at: .zero)
    }

    // Each action has one simple branch; a split would only spread the list over several places.
    // swiftlint:disable cyclomatic_complexity
    /// Handles something that happened and says what the player must do.
    public mutating func handle(_ action: PracticeAction) -> PlaybackEffect {
        switch action {
        case .addSectionStart(let position, let name):
            addSectionStart(at: position, name: name)

        case .finishRound:
            finishRound()

        case .goTo(let position):
            goTo(position)

        case .loopBars(let bars):
            loopBars(bars)

        case .moveStrokes(let shift):
            moveStrokes(by: shift)

        case .reach(let position):
            reach(position)

        case .removeSectionStart(let index):
            removeSectionStart(at: index)

        case .removeSpot(let spot):
            removeSpot(spot)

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

        case .setTempo(let beatsPerMinute):
            setTempo(beatsPerMinute)

        case .skip(let count):
            skip(count)

        case .startOver:
            startOver()

        case .stepTempo(let count):
            stepTempo(by: count)

        case .togglePlayback:
            togglePlayback()

        case .toggleTempo:
            toggleTempo()
        }
    }
    // swiftlint:enable cyclomatic_complexity
}
