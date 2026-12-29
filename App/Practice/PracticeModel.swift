import Foundation
import Notation
import Observation
import PracticeCore

/// Joins the practice session with the player and with the screen.
@Observable
final class PracticeModel {
    /// The time between two taps that count as a double tap, in seconds.
    private static let doubleTapTime: TimeInterval = 0.33

    /// The title of the song.
    let title: String
    /// The state of practicing.
    private(set) var session: PracticeSession
    /// What the finger of the drummer shows and does not do yet, or nothing if none shows anything.
    private(set) var preview: Preview?
    /// The song in the terms of the package that draws the notes.
    private(set) var picture: SongPicture
    /// Tells the picture from all others, also from those of other songs.
    private(set) var pictureVersion: UUID = .init()
    /// The way in which the notes are drawn.
    var style: NotationStyle = .blocks
    /// The value that a finger changes, large beside the finger.
    let bubble: BubbleModel = .init()
    /// Knows on which control for the tempo or a loudness a finger lies.
    let held: HeldValueModel = .init()
    /// Opens the controls that live beside the camera island while the iPhone lies on its side.
    let island: IslandModel = .init()
    /// What the drummer should know until the song plays: that its files are new, or that its sound is still loading.
    var news: String?
    /// Tells whether the song is about to open again with other files, so that a change here would get lost.
    var isClosing: Bool = false

    /// How many times larger than usual the drummer wants the notes of the whole song.
    @ObservationIgnored var zoom: Double = 1 {
        didSet { zoomChanged(zoom) }
    }
    /// Keeps the size of the notes.
    @ObservationIgnored var zoomChanged: (Double) -> Void = { _ in
        // Set by the state of the app.
    }
    /// Hears that the whole song is over.
    @ObservationIgnored var songEnded: () -> Void = {
        // Set by the state of the app.
    }
    /// What the last frame of the notes showed, or nothing before the first one.
    @ObservationIgnored private(set) var stage: StageReport?
    /// Counts how smoothly the notes ran since the song was opened.
    @ObservationIgnored private(set) var frames: FrameMeter = .init()
    /// The song as the picture shows it.
    @ObservationIgnored private var drawnSong: Song
    /// The pictures of the song on which a finger lies.
    ///
    /// A new picture would lose the finger, so it waits.
    @ObservationIgnored var touchedPictures: Set<TouchedPicture> = [] {
        didSet {
            if preview == nil {
                showSong()
            }
        }
    }
    /// Asks for the sound, because the drummer has started the song before a player was ready.
    @ObservationIgnored var soundMissing: () -> Void = {
        // Set by what gets the sound ready.
    }
    /// Plays what the session asks for, or nothing until the sound of the song is ready.
    @ObservationIgnored private var player: (any Player)?
    /// Keeps the changes of the drummer.
    @ObservationIgnored private var save: (PracticeSession) -> Void
    /// The place that the drummer heard last while the song played.
    @ObservationIgnored private(set) var heardPosition: PracticeCore.Position?
    /// The number of rounds that the session knows to be finished since the player started.
    @ObservationIgnored private var knownRounds: Int = 0
    /// The number of times that the drummer started the song.
    @ObservationIgnored private var startCount: Int = 0
    /// The time of the last tap that started or stopped the song, or nothing after a double tap.
    @ObservationIgnored private var lastTap: TimeInterval?

    /// Tells whether the sound of the song is ready.
    var hasSound: Bool { player != nil }

    /// What the screen shows: the state of practicing, or the one that the finger would lead to.
    var shown: PracticeSession { preview?.session ?? session }

    /// Prepares a song for practicing.
    ///
    /// - Parameters:
    ///   - title: The title of the song.
    ///   - session: The state of practicing.
    ///   - player: Plays what the session asks for, or nothing if the sound of the song is not ready yet.
    ///   - save: Keeps the changes of the drummer.
    init(
        title: String,
        session: PracticeSession,
        player: (any Player)?,
        save: @escaping (PracticeSession) -> Void
    ) {
        self.title = title
        self.session = session
        self.player = player
        self.save = save
        drawnSong = session.song
        picture = SongPicture(session.song)
    }

    /// Does something that the drummer wants.
    func send(_ action: PracticeAction) {
        guard !isClosing else {
            news = "Updating the song"
            return
        }
        endScrub()
        if session.isPlaying, let heardPosition: PracticeCore.Position {
            // The session only knows the last beat, but what follows starts from the place that the drummer hears.
            _ = session.handle(.reach(heardPosition))
        }
        heardPosition = nil
        let old: PracticeSession = session
        let effect: PlaybackEffect = session.handle(action)
        player?.follow(session, after: old)
        play(effect)
        if session.isPlaying, !old.isPlaying || action == .startOver {
            startCount += 1
            news = nil
        }
        if let preview: Preview {
            // Another finger still marks bars, and the screen shows the change below them too.
            self.preview = Preview(of: preview.action, as: preview.kind, in: session)
        }
        showSong()
        if session.record != old.record || session.settings != old.settings {
            save(session)
        }
    }

    /// Lets a player make the sound, which is ready only after the notes of the song.
    ///
    /// Everything that the drummer did in the meantime holds. So if they have started the song, it plays now.
    ///
    /// - Parameters:
    ///   - player: The player.
    ///   - old: The state of practicing for which the player got ready.
    func take(_ player: any Player, readyFor old: PracticeSession) {
        self.player = player
        session.renewStart()
        player.follow(session, after: old)
        // While a finger moves the song, it is silent.
        if session.isPlaying, preview?.kind != .scrub {
            news = nil
            play(.restart)
        }
    }

    /// Takes what the app has learned about the recordings since the notes are on the screen, and keeps it.
    ///
    /// A song that is about to open again keeps nothing, because its files can be other ones by now.
    func learn(_ change: (inout PracticeSession) -> Void) {
        let old: PracticeSession = session
        change(&session)
        if preview == nil {
            showSong()
        }
        if session != old, !isClosing {
            save(session)
        }
    }

    /// Keeps no more changes, because the library has another version of the song by now.
    func retire() {
        save = { _ in
            // The other version keeps what the drummer does from now on.
        }
    }

    /// Draws the song anew if it no longer looks as in the picture and no finger lies on it.
    private func showSong() {
        if touchedPictures.isEmpty, !session.song.looksLike(drawnSong) {
            drawnSong = session.song
            picture = SongPicture(session.song)
            pictureVersion = UUID()
        }
    }

    /// Lets the player do what a change of the session asks for.
    ///
    /// Without a player, the session remembers it until the sound is ready.
    private func play(_ effect: PlaybackEffect) {
        guard let player: any Player else {
            if session.isPlaying {
                soundMissing()
            }
            return
        }
        player.perform(effect, of: session)
        if effect == .move || effect == .restart {
            knownRounds = 0
        }
    }

    /// Does what the drummer wants with a finger on a picture of the song or with a pedal.
    func handle(_ gesture: StageGesture) {
        switch gesture {
        case .cancel:
            endScrub()
            preview = nil
            bubble.release()
            showSong()

        case .endScrub:
            endScrub()

        case .perform(let action):
            perform(action)

        case .preview(let action, let point):
            show(action, as: .mark)
            bubble.show(Bubble(barCount: shown.loopBars.count, point: point))

        case .scrub(let place):
            scrub(to: place)

        case .tap(let time):
            tap(at: time)

        case .zoom(let size):
            zoom = size
        }
    }

    /// Starts the song where it stopped, or stops it.
    ///
    /// A second tap at once starts it from the beginning. The first one does not wait for it, because the drummer must
    /// not wait for a second tap that never comes.
    func tap(at time: TimeInterval) {
        let isSecond: Bool = lastTap.map { last in time - last < Self.doubleTapTime } ?? false
        lastTap = isSecond ? nil : time
        if isSecond {
            send(.startOver)
        } else {
            togglePlayback()
        }
    }

    /// Follows the player and returns what the notes show at a time on the clock of the display.
    ///
    /// While a finger marks other bars, the player goes on.
    func follow(at time: TimeInterval) -> StageMoment {
        let moment: Moment = listen(at: time)
        return StageMoment(
            scene: NotesCamera.Scene(
                position: moment.position.sixteenths,
                loop: shownLoop?.sixteenths,
                isSection: shown.stage == .section,
                restingLoops: shown.restingLoops,
                isPlaying: session.isPlaying,
                startCount: startCount,
                isScrubbed: preview?.kind == .scrub
            ),
            isSounding: moment.phase == .playing,
            sign: session.isPlaying ? StageSign(during: moment.phase) : .start
        )
    }

    /// Follows the player and returns what the drummer hears at a time on the clock of the display.
    private func listen(at time: TimeInterval) -> Moment {
        if let preview: Preview, preview.kind == .scrub {
            return .stopped(at: preview.session.position, after: knownRounds)
        }
        let moment: Moment =
            player?.moment(at: time)
            ?? Moment(phase: .starting, position: session.round.start, finishedRounds: 0, round: nil)
        guard session.isPlaying else {
            return .stopped(at: session.position, after: moment.finishedRounds)
        }
        guard !finishRounds(heard: moment) else {
            return listen(at: time)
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
    func showed(_ frame: StageReport) {
        stage = frame
        island.follow(after: frame.interval, isPlaying: session.isPlaying, isTouched: held.isTouched)
        if frame.isSounding {
            frames.add(time: frame.time, interval: frame.interval)
        } else {
            frames.pause()
        }
    }

    /// Does what the finger showed.
    private func perform(_ action: PracticeAction) {
        endScrub()
        preview = nil
        bubble.release()
        send(action)
    }

    /// Shows what an action would do.
    private func show(_ action: PracticeAction, as kind: Preview.Kind) {
        if kind != .scrub {
            endScrub()
        }
        preview = Preview(of: action, as: kind, in: session)
    }

    /// Moves through the song with a finger; the song is silent meanwhile.
    private func scrub(to place: PracticeCore.Position) {
        if session.isPlaying, preview?.kind != .scrub {
            // Right after a count-in, the session does not know yet that the song itself plays.
            _ = heardPosition.map { place in session.handle(.reach(place)) }
            player?.stop()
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
        if session.isPlaying, session.song.isOver(at: place) {
            send(.togglePlayback)
        }
        send(.goTo(place))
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
            player?.stop()
            // The song starts anew when the drummer comes back to it.
            save(session)
            songEnded()
            return true
        }
        let round: Round = moment.round ?? session.round
        // The sound can also be over because the player learned too late what follows.
        if moment.phase == .stopped || round.ranges != session.round.ranges {
            player?.play(session.round)
            knownRounds = 0
        } else if round != session.round {
            player?.update(session.round)
        }
        player?.setNextRound(session.nextRound)
        return knownRounds == 0
    }
}
