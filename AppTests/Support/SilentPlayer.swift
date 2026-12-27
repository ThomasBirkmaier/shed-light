import Foundation
import PracticeCore

@testable import ShedLight

/// A player without sound, which only keeps the time.
final class SilentPlayer: Player {
    /// A round that started at some time.
    private struct Run {
        /// The course of the round.
        let timeline: RoundTimeline
        /// The time at which the round started, or would have started at its current tempo.
        let start: TimeInterval
        /// The number of rounds that ended before it.
        let finishedRounds: Int

        /// The time at which the round ends.
        var end: TimeInterval { start + timeline.duration }
    }

    /// The song that the rounds belong to.
    private var song: Song
    /// The second of the recordings at which the song starts.
    private(set) var offset: Double
    /// How much louder the recordings play, in decibels.
    private(set) var gain: Double = 0
    /// Tells the current time on the clock of the display.
    private let now: () -> TimeInterval
    /// The round that plays, or nothing if the player is silent.
    private var run: Run?
    /// The round that follows.
    private var nextRound: Round?
    /// The place at which the player stopped.
    private var restingPlace: Position = .zero
    /// The number of rounds that ended before the player stopped.
    private var restingCount: Int = 0
    /// How often the player started a round with a gap before it.
    private(set) var startCount: Int = 0

    /// Creates a player for a song.
    ///
    /// - Parameters:
    ///   - song: The song that the rounds belong to.
    ///   - now: Tells the current time on the clock of the display.
    init(song: Song, now: @escaping () -> TimeInterval) {
        self.song = song
        offset = song.placement.audioOffset
        self.now = now
    }

    func play(_ round: Round) {
        run = Run(
            timeline: RoundTimeline(round: round, song: song, movingTo: nil), start: now(), finishedRounds: 0
        )
        nextRound = nil
        startCount += 1
    }

    func move(to round: Round, next: Round?) {
        let time: TimeInterval = now()
        let moment: Moment = moment(at: time)
        guard moment.phase == .playing,
            round.ranges.contains(where: { range in range.contains(moment.position) })
        else {
            play(round)
            return
        }
        let timeline: RoundTimeline = .init(round: round, song: song, movingTo: moment.position)
        run = Run(timeline: timeline, start: time, finishedRounds: 0)
        nextRound = next
    }

    func setNextRound(_ round: Round?) {
        nextRound = round
    }

    func update(_ round: Round) {
        let time: TimeInterval = now()
        advance(to: time)
        guard let run: Run else {
            return
        }
        let timeline: RoundTimeline = .init(round: round, song: song, movingTo: nil)
        let passed: Double = time - run.start
        let isCountingIn: Bool = run.timeline.countIn(at: passed) != nil
        let place: Double =
            isCountingIn
            ? passed / run.timeline.countInDuration * timeline.countInDuration
            : timeline.time(of: run.timeline.position(at: passed))
        self.run = Run(timeline: timeline, start: time - place, finishedRounds: run.finishedRounds)
    }

    func setClick(_: ClickGrid) {
        // Nothing sounds, so it does not matter.
    }

    func setOffset(_ offset: Double) {
        self.offset = offset
    }

    func setGain(_ gain: Double) {
        self.gain = gain
    }

    func replaceSong(with song: Song, click _: ClickGrid) {
        stop()
        self.song = song
        offset = song.placement.audioOffset
    }

    func stop() {
        advance(to: now())
        rest()
    }

    func moment(at time: TimeInterval) -> Moment {
        advance(to: time)
        guard let run: Run else {
            return Moment(phase: .stopped, position: restingPlace, finishedRounds: restingCount, round: nil)
        }
        let passed: Double = time - run.start
        return Moment(
            phase: run.timeline.countIn(at: passed).map(Moment.Phase.countIn) ?? .playing,
            position: run.timeline.position(at: passed),
            finishedRounds: run.finishedRounds,
            round: run.timeline.round
        )
    }

    /// Goes on to the round that plays at a time.
    private func advance(to time: TimeInterval) {
        while let run: Run, run.end <= time {
            guard let round: Round = nextRound else {
                rest()
                restingCount = run.finishedRounds + 1
                return
            }
            nextRound = nil
            self.run = Run(
                timeline: RoundTimeline(round: round, song: song, movingTo: nil),
                start: run.end,
                finishedRounds: run.finishedRounds + 1
            )
        }
    }

    /// Becomes silent at the current place.
    private func rest() {
        guard let run: Run else {
            return
        }
        restingPlace = run.timeline.position(at: now() - run.start)
        restingCount = run.finishedRounds
        self.run = nil
        nextRound = nil
    }
}
