import Foundation
import Notation
import Observation
import PracticeCore

/// Joins the practice session with the player and with the screen.
@Observable
final class PracticeModel {
    /// The title of the song.
    let title: String
    /// The state of practicing.
    private(set) var session: PracticeSession
    /// The beat of the count-in that sounds, or nothing while the song plays or the player is silent.
    private(set) var countIn: CountIn?
    /// What the drummer just changed, for a short look, or nothing after a moment.
    private(set) var notice: Notice?
    /// The bars under the finger of the drummer, or nothing if no finger marks any.
    private(set) var markedBars: PositionRange?
    /// The overview of the whole song, or nothing while the notes are on the stage.
    var overview: OverviewModel?
    /// The song in the terms of the package that draws the notes.
    private(set) var picture: SongPicture
    /// Tells the picture from all others, also from those of other songs.
    private(set) var pictureVersion: UUID = .init()
    /// The way in which the notes are drawn.
    var style: NotationStyle = .blocks
    /// The number of bars that the drummer wants in a row, or nothing if the size of the stage decides.
    var barsPerRow: Int?

    /// The number of notices so far, which tells two equal ones apart.
    private(set) var noticeCount: Int = 0

    /// Counts how smoothly the notes ran since the song was opened.
    @ObservationIgnored private(set) var frames: FrameMeter = .init()
    /// Plays what the session asks for.
    @ObservationIgnored private let player: any Player
    /// Keeps the changes and the progress of the drummer.
    @ObservationIgnored private let save: (PracticeSession) -> Void
    /// The place that the drummer heard last while the song played.
    @ObservationIgnored private var heardPosition: PracticeCore.Position?
    /// The number of rounds that the session knows to be finished since the player started.
    @ObservationIgnored private var knownRounds: Int = 0

    /// The place that the drummer hears.
    var position: PracticeCore.Position { session.position }

    /// The index of the section that the drummer hears.
    var playedSectionIndex: Int { session.song.sectionIndex(at: session.position) }

    /// Everything that decides how the stage looks, apart from the time that plays.
    var notes: NotesContent {
        let isPlace: Bool = session.stage == .fill || session.stage == .riff
        return NotesContent(
            picture: picture,
            version: pictureVersion,
            range: session.stage == .song ? .zero..<session.song.end : session.loop,
            target: isPlace
                ? session.spot.map(\.range).flatMap { range in range.isEmpty ? nil : range } : nil,
            visibility: visibility,
            style: style,
            barsPerRow: barsPerRow
        )
    }

    /// Which notes the stage shows.
    private var visibility: Excerpt.Visibility {
        switch session.settings.notation {
        case .everything:
            .all

        case .fills:
            .fills

        case .memory:
            .beats

        case .structure:
            .order
        }
    }

    /// Prepares a song for practicing.
    ///
    /// - Parameters:
    ///   - title: The title of the song.
    ///   - session: The state of practicing.
    ///   - player: Plays what the session asks for.
    ///   - save: Keeps the changes and the progress of the drummer.
    init(
        title: String,
        session: PracticeSession,
        player: any Player,
        save: @escaping (PracticeSession) -> Void
    ) {
        self.title = title
        self.session = session
        self.player = player
        self.save = save
        picture = SongPicture(session.song)
    }

    /// Handles something that the drummer did, and shows a notice about it if there is one.
    func send(_ action: PracticeAction) {
        if session.isPlaying, let heardPosition: PracticeCore.Position {
            // The session only knows the last beat, but what follows starts from the place that the drummer hears.
            _ = session.handle(.reach(heardPosition))
        }
        heardPosition = nil
        let old: PracticeSession = session
        let effect: PlaybackEffect = session.handle(action)
        switch effect {
        case .nothing:
            break

        case .restart:
            player.play(session.round)
            knownRounds = 0

        case .stop:
            player.stop()
            countIn = nil

        case .update:
            player.update(session.round)
        }
        if session.isPlaying {
            player.setNextRound(session.nextRound)
        }
        if session.song != old.song {
            picture = SongPicture(session.song)
            pictureVersion = UUID()
        }
        if session.audibleNotes != old.audibleNotes {
            player.setNotes(session.audibleNotes)
        }
        if session.settings.announcement != old.settings.announcement {
            player.setClick(session.song.clickGrid(announcing: session.settings.announcement))
        }
        if session.record != old.record || session.settings != old.settings {
            save(session)
        }
        show(Notice(of: action, before: old, after: session))
    }

    /// Does what the drummer wants with a touch on the stage or with a key of a pedal.
    func handle(_ gesture: StageGesture) {
        switch gesture {
        case .cancelMark:
            markedBars = nil

        case .confirm:
            send(.confirm)

        case .loop(let start, let end):
            markedBars = nil
            send(.addLoop(wholeBars(from: start, to: end)))

        case .mark(let start, let end):
            markedBars = wholeBars(from: start, to: end)

        case .skip(let count):
            send(.skip(count))

        case .stepTempo(let steps):
            send(.stepTempo(steps))

        case .toggle:
            send(.togglePlayback)

        case .zoomOut:
            openOverview()
        }
    }

    /// Stops the song if it plays.
    func stop() {
        if session.isPlaying {
            send(.togglePlayback)
        }
    }

    /// Changes one of the settings.
    func set<Value>(_ setting: WritableKeyPath<PracticeSettings, Value>, to value: Value) {
        var settings: PracticeSettings = session.settings
        settings[keyPath: setting] = value
        send(.setSettings(settings))
    }

    /// Follows the player and returns what the drummer hears at a time on the clock of the display.
    func follow(at time: TimeInterval) -> Moment {
        let moment: Moment = player.moment(at: time)
        guard session.isPlaying else {
            return Moment(
                phase: .stopped,
                position: session.position,
                finishedRounds: moment.finishedRounds,
                round: nil
            )
        }
        guard !finishRounds(heard: moment) else {
            return player.moment(at: time)
        }
        if case .countIn(let beat) = moment.phase {
            countIn = countIn == beat ? countIn : beat
        } else if countIn != nil {
            countIn = nil
        }
        if session.isPlaying, moment.phase == .playing {
            heardPosition = moment.position
            if isNewBeat(moment.position) {
                _ = session.handle(.reach(moment.position))
            }
        }
        return moment
    }

    /// Counts a frame of the stage; only those of a playing song tell how smoothly the notes run.
    func count(time: TimeInterval, interval: TimeInterval, isPlaying: Bool) {
        if isPlaying {
            frames.add(time: time, interval: interval)
        } else {
            frames.pause()
        }
    }

    /// Takes the notice away, unless a newer one has replaced it.
    func dismissNotice(number: Int) {
        if number == noticeCount {
            notice = nil
        }
    }

    /// Shows a notice for a moment.
    func show(_ notice: Notice?) {
        guard let notice: Notice else {
            return
        }
        self.notice = notice
        noticeCount += 1
    }

    /// Returns the whole bars from one place to another, whichever of them comes first.
    private func wholeBars(
        from start: PracticeCore.Position,
        to end: PracticeCore.Position
    ) -> PositionRange {
        let song: Song = session.song
        let first: PracticeBar = song.practiceBars[song.practiceBarIndex(at: min(start, end))]
        let last: PracticeBar = song.practiceBars[song.practiceBarIndex(at: max(start, end))]
        return first.range.lowerBound..<last.range.upperBound
    }

    /// Tells the session if a round ended since the last look.
    ///
    /// - Parameter moment: What the drummer hears.
    /// - Returns: True if the player started anew, so that the moment holds no longer.
    private func finishRounds(heard moment: Moment) -> Bool {
        guard knownRounds < moment.finishedRounds else {
            return false
        }
        // If the app could not look for a while, the same round came several times and counts once.
        knownRounds = moment.finishedRounds
        heardPosition = nil
        finishRound(heard: moment)
        return session.isPlaying && knownRounds == 0
    }

    /// Tells the session that a round ended and brings a player that went another way back to it.
    private func finishRound(heard moment: Moment) {
        let old: PracticeSession = session
        guard session.handle(.finishRound) != .stop else {
            player.stop()
            countIn = nil
            save(session)
            return
        }
        if let round: Round = moment.round, round != session.round {
            if round.ranges == session.round.ranges {
                player.update(session.round)
            } else {
                player.play(session.round)
                knownRounds = 0
            }
        }
        player.setNextRound(session.nextRound)
        if session.record != old.record {
            save(session)
        }
        show(Notice(of: .finishRound, before: old, after: session))
    }

    /// Tells whether a place lies in another beat than the one that the session knows.
    private func isNewBeat(_ position: Position) -> Bool {
        let bar: PracticeBar = session.song.practiceBars[session.song.practiceBarIndex(at: session.position)]
        guard bar.range.contains(position) else {
            return true
        }
        let beat: Int = bar.timeSignature.ticksPerBeat
        let start: Position = bar.range.lowerBound
        return start.distance(to: position) / beat != start.distance(to: session.position) / beat
    }
}
