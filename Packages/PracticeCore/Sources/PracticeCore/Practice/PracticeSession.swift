/// The state of practising one song.
///
/// The session plays nothing itself. It handles what the drummer and the player do, and says what to play: `round`
/// now and `nextRound` after it. The player switches to the next round on its own, so that no gap opens, and reports
/// it with `finishRound`. Report that before any action that comes after the switch, and report the place that the
/// drummer hears with `reach` before any action that can change what repeats.
public struct PracticeSession: Hashable, Sendable {
    /// The song with the changes of the drummer.
    public internal(set) var song: Song

    /// The changes, the tempo, the loops and the place of the drummer; the app stores them.
    ///
    /// While the music plays, only an action of the drummer changes the record.
    public internal(set) var record: SongRecord

    /// How the drummer wants to practise; the app stores it.
    public internal(set) var settings: PracticeSettings

    /// Tells whether the player plays.
    public internal(set) var isPlaying: Bool = false

    /// The last place that the player reached, or where the music goes on next.
    public internal(set) var position: Position = .zero

    /// The round that plays now, or the one that plays next if nothing plays.
    public internal(set) var round: Round

    /// Tells whether the player has started to count in and has not reached a place of the song since.
    var isCountingIn: Bool = false

    /// Opens a song as the drummer left it, without playing it.
    public init(song: Song, record: SongRecord, settings: PracticeSettings) {
        let isUpToDate: Bool = song.edits == record.edits && song.placement == record.placement
        self.song = isUpToDate ? song : song.with(edits: record.edits, placement: record.placement)
        self.record = record
        self.record.loops = record.loops.settled(in: self.song)
        self.settings = settings
        round = Round(ranges: [], start: .zero, tempoRatio: Tempo.original, countInBeats: 0)
        position = min(record.position, self.song.end)
        _ = resume()
    }

    /// Handles something that happened and says what the player must do.
    public mutating func handle(_ action: PracticeAction) -> PlaybackEffect {
        let effect: PlaybackEffect = respond(to: action)
        if !isPlaying || !action.isReport {
            record.position = position
        }
        return effect
    }

    // Each action has one simple branch; a split would only spread the list over several places.
    // swiftlint:disable cyclomatic_complexity
    /// Changes the state after something that happened and returns what the player must do.
    private mutating func respond(to action: PracticeAction) -> PlaybackEffect {
        switch action {
        case .addSectionStart(let position, let name):
            addSectionStart(at: position, name: name)

        case .finishRound:
            finishRound()

        case .goTo(let position):
            goTo(position)

        case .loopBars(let bars):
            loopBars(bars)

        case .moveMarking(let bars):
            moveMarking(to: bars)

        case .moveStrokes(let shift):
            moveStrokes(by: shift)

        case .reach(let position):
            reach(position)

        case .releaseLoop:
            releaseLoop()

        case .removeSectionStart(let index):
            removeSectionStart(at: index)

        case .removeSpot(let spot):
            removeSpot(spot)

        case .restoreSpots:
            restoreSpots()

        case .restoreStrokes:
            restoreStrokes()

        case .selectSection(let index):
            selectSection(index)

        case .setGain(let decibels):
            setGain(decibels)

        case .setSettings(let settings):
            setSettings(settings)

        case .setTempo(let beatsPerMinute):
            setTempo(beatsPerMinute)

        case .skip(let count):
            skip(count)

        case .startOver:
            startOver()

        case .stepTempo(let count):
            stepTempo(by: count)

        case .toggleLoop(let place):
            toggleLoop(at: place)

        case .togglePlayback:
            togglePlayback()

        case .toggleTempo:
            toggleTempo()
        }
    }
    // swiftlint:enable cyclomatic_complexity
}
