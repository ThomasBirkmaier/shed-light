import Foundation
import Notation
import Observation
import PracticeCore

/// Joins the practice session with the player and with the screen.
@Observable
final class PracticeModel {
    /// The time between two taps that count as a double tap, in seconds.
    private static let doubleTapTime: TimeInterval = 0.33
    /// The length of the end of the song from which the music does not go on, in sixteenth notes.
    private static let endLength: Double = 0.05
    /// How long the number of bars stays after the finger is gone, in seconds.
    private static let barCountStay: TimeInterval = 0.2

    /// The title of the song.
    let title: String
    /// The state of practicing.
    private(set) var session: PracticeSession
    /// The beat of the count-in that sounds, or nothing while the song plays or the player is silent.
    private(set) var countIn: CountIn?
    /// What the finger of the drummer shows and does not do yet, or nothing if none shows anything.
    private(set) var preview: Preview?
    /// The loop of which the drummer let go last, or nothing while one repeats.
    private(set) var restingLoop: RestingLoop?
    /// The song in the terms of the package that draws the notes.
    private(set) var picture: SongPicture
    /// Tells the picture from all others, also from those of other songs.
    private(set) var pictureVersion: UUID = .init()
    /// The way in which the notes are drawn.
    var style: NotationStyle = .blocks
    /// The value that a finger changes, large beside the finger.
    let bubble: BubbleModel = .init()

    /// How many times larger than usual the drummer wants the notes of the whole song.
    @ObservationIgnored var zoom: Double = 1 {
        didSet { zoomChanged(zoom) }
    }
    /// Keeps the size of the notes.
    @ObservationIgnored var zoomChanged: (Double) -> Void = { _ in
        // Set by the state of the app.
    }
    /// The part of the song that the notes show, or nothing before their first frame.
    @ObservationIgnored private(set) var stageWindow: PositionRange?
    /// Tells whether the drummer moved the notes away from the loop.
    @ObservationIgnored private(set) var isStageAside: Bool = false
    /// Counts how smoothly the notes ran since the song was opened.
    @ObservationIgnored private(set) var frames: FrameMeter = .init()
    /// Plays what the session asks for.
    @ObservationIgnored private let player: any Player
    /// Keeps the changes of the drummer.
    @ObservationIgnored private let save: (PracticeSession) -> Void
    /// The place that the drummer heard last while the song played.
    @ObservationIgnored private(set) var heardPosition: PracticeCore.Position?
    /// The number of rounds that the session knows to be finished since the player started.
    @ObservationIgnored private var knownRounds: Int = 0
    /// The number of times that the drummer started the song.
    @ObservationIgnored private var startCount: Int = 0
    /// The time of the last tap that started or stopped the song, or nothing after a double tap.
    @ObservationIgnored private var lastTap: TimeInterval?

    /// What the screen shows: the state of practicing, or the one that the finger would lead to.
    var shown: PracticeSession { preview?.session ?? session }

    /// The bars that repeat on the screen, or nothing if the whole song does.
    var shownLoop: PositionRange? { shown.stage == .song ? nil : shown.loop }

    /// The bars that repeated before the whole song did, or nothing if there are none.
    var shownRestingLoop: PositionRange? { shown.stage == .song ? restingLoop?.range : nil }

    /// Prepares a song for practicing.
    ///
    /// - Parameters:
    ///   - title: The title of the song.
    ///   - session: The state of practicing.
    ///   - player: Plays what the session asks for.
    ///   - save: Keeps the changes of the drummer.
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

    /// Does something that the drummer wants.
    func send(_ action: PracticeAction) {
        endScrub()
        if session.isPlaying, let heardPosition: PracticeCore.Position {
            // The session only knows the last beat, but what follows starts from the place that the drummer hears.
            _ = session.handle(.reach(heardPosition))
        }
        heardPosition = nil
        let old: PracticeSession = session
        play(session.handle(action))
        restingLoop = .after(old, resting: restingLoop, now: session)
        if session.isPlaying, !old.isPlaying || action == .startOver {
            startCount += 1
        }
        if session.song != old.song {
            picture = SongPicture(session.song)
            pictureVersion = UUID()
        }
        if session.settings.announcement != old.settings.announcement {
            player.setClick(session.song.clickGrid(announcing: session.settings.announcement))
        }
        if session.record != old.record || session.settings != old.settings {
            save(session)
        }
    }

    /// Lets the player do what a change of the session asks for.
    private func play(_ effect: PlaybackEffect) {
        switch effect {
        case .move:
            player.move(to: session.round)
            knownRounds = 0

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
    }

    /// Does what the drummer wants with a finger on a picture of the song or with a pedal.
    func handle(_ gesture: StageGesture) {
        switch gesture {
        case .cancel:
            endScrub()
            preview = nil
            bubble.release(after: Self.barCountStay)

        case .endScrub:
            endScrub()

        case .mark(let bars, let point):
            show(.loopBars(bars), as: .mark)
            showBarCount(at: point)

        case .perform(let action):
            perform(action)

        case .preview(let action, let point):
            show(action, as: .place)
            if let point: CGPoint {
                showBarCount(at: point)
            }

        case .scrub(let place):
            scrub(to: place)

        case .tap(let time):
            tap(at: time)

        case .toggleLoop:
            let resting: PracticeAction? = session.stage == .song ? restingLoop?.action : .setStage(.song)
            resting.map(perform)

        case .zoom(let size):
            zoom = size
        }
    }

    /// Starts the song where it stopped, or stops it.
    ///
    /// A second tap at once starts it from the beginning. The first one does not wait for it, because the drummer must
    /// not wait for a second tap that never comes. At the end of the song nothing is left to play, so there the first
    /// one starts from the beginning too.
    func tap(at time: TimeInterval) {
        endScrub()
        let isSecond: Bool = lastTap.map { last in time - last < Self.doubleTapTime } ?? false
        lastTap = isSecond ? nil : time
        let isAtEnd: Bool = !session.isPlaying && isEnd(session.position)
        send(isSecond || isAtEnd ? .startOver : .togglePlayback)
    }

    /// Follows the player and returns what the notes show at a time on the clock of the display.
    ///
    /// While a finger shows another loop, the player goes on. If its place does not lie in that loop, the notes show
    /// the place at which the loop would start.
    func follow(at time: TimeInterval) -> StageMoment {
        let moment: Moment = listen(at: time)
        let loop: Range<Double>? = shownLoop?.sixteenths
        var position: Double = moment.position.sixteenths
        var isSounding: Bool = moment.phase == .playing
        if let preview: Preview, preview.kind == .place, loop?.contains(position) == false {
            position = preview.session.position.sixteenths
            isSounding = false
        }
        return StageMoment(
            scene: NotesCamera.Scene(
                position: position,
                loop: loop,
                restingLoop: shownRestingLoop?.sixteenths,
                isPlaying: session.isPlaying,
                startCount: startCount,
                isScrubbed: preview?.kind == .scrub
            ),
            isSounding: isSounding
        )
    }

    /// Follows the player and returns what the drummer hears at a time on the clock of the display.
    private func listen(at time: TimeInterval) -> Moment {
        if let preview: Preview, preview.kind == .scrub {
            return Moment(
                phase: .stopped,
                position: preview.session.position,
                finishedRounds: knownRounds,
                round: nil
            )
        }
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
            return listen(at: time)
        }
        if case .countIn(let beat) = moment.phase {
            countIn = countIn == beat ? countIn : beat
        } else if countIn != nil {
            countIn = nil
        }
        if moment.phase == .playing {
            heardPosition = moment.position
            if !session.song.isSameBeat(moment.position, session.position) {
                _ = session.handle(.reach(moment.position))
            }
        }
        return moment
    }

    /// Takes what a frame of the notes showed; only those of a playing song tell how smoothly the notes run.
    ///
    /// - Parameters:
    ///   - camera: The view of the song.
    ///   - time: The time at which the frame appears.
    ///   - interval: The time between two frames.
    ///   - isSounding: Whether the song sounds.
    func showed(
        through camera: NotesCamera, at time: TimeInterval, after interval: TimeInterval, isSounding: Bool
    ) {
        let window: Range<Double> = camera.window
        stageWindow = Position(sixteenths: window.lowerBound)..<Position(sixteenths: window.upperBound)
        isStageAside = camera.isAside
        if isSounding {
            frames.add(time: time, interval: interval)
        } else {
            frames.pause()
        }
    }

    /// Does what the finger showed.
    private func perform(_ action: PracticeAction) {
        endScrub()
        preview = nil
        bubble.release(after: Self.barCountStay)
        send(action)
    }

    /// Shows what an action would do.
    private func show(_ action: PracticeAction, as kind: Preview.Kind) {
        if kind != .scrub {
            endScrub()
        }
        var next: PracticeSession = session
        _ = next.handle(action)
        preview = Preview(session: next, kind: kind)
    }

    /// Shows beside a finger how many bars it makes repeat.
    private func showBarCount(at point: CGPoint) {
        bubble.show(Bubble(barCount: shown.loopBars.count, point: point))
    }

    /// Moves through the song with a finger; the song is silent meanwhile.
    private func scrub(to place: PracticeCore.Position) {
        if session.isPlaying, preview?.kind != .scrub {
            player.stop()
            countIn = nil
        }
        show(.goTo(place), as: .scrub)
    }

    /// Goes on exactly at the place to which a finger moved the song, or stands still at the end of the song.
    private func endScrub() {
        guard let preview: Preview, preview.kind == .scrub else {
            return
        }
        self.preview = nil
        // The player was silent, so what it played last does not count.
        heardPosition = nil
        let place: PracticeCore.Position = preview.session.position
        if session.isPlaying, isEnd(place) {
            send(.togglePlayback)
        }
        send(.goTo(place))
    }

    /// Tells whether nothing of the song is left after a place.
    private func isEnd(_ place: PracticeCore.Position) -> Bool {
        session.song.end.sixteenths - place.sixteenths < Self.endLength
    }

    /// Tells the session if a round ended since the last look.
    ///
    /// - Parameter moment: What the drummer hears.
    /// - Returns: True if the player started anew or the song is over, so that the moment holds no longer.
    private func finishRounds(heard moment: Moment) -> Bool {
        guard knownRounds < moment.finishedRounds else {
            return false
        }
        // If the app could not look for a while, the same round came several times and counts once.
        knownRounds = moment.finishedRounds
        heardPosition = nil
        guard session.handle(.finishRound) != .stop else {
            player.stop()
            return true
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
        return knownRounds == 0
    }
}
