import AudioEngine
import Foundation
import PracticeCore

/// Plays the rounds of a practice session with sound.
final class EnginePlayer: Player {
    /// The number of the last round that the engine got from any player.
    ///
    /// The engine remembers its last round also after it took another song, so no number may come twice.
    private static var lastNumber: UInt64 = 0
    /// The number of samples in which the engine takes a song, because it fades out the one before.
    static let songLength: Int = 1_024
    /// The number of samples in which the engine takes a setting, too few to miss them at the start of a round.
    static let settingLength: Int = 64

    /// The song that the engine got in the place of the one that it had loaded, for example because its notes moved.
    private(set) var replacement: PracticeCore.Song?

    /// Makes the sound and keeps the only clock.
    private let engine: Engine
    /// Makes sure that the device takes the sound.
    private let wakeOutput: () -> Void
    /// Tells how long the sound needs to the ear of the drummer, in seconds.
    private let delay: () -> TimeInterval
    /// Changes how much louder the recordings play, in decibels.
    private let changeGain: (Double) -> Void
    /// Lets the engine take what it was told within a number of samples if no device asks it for sound.
    ///
    /// Otherwise what the drummer changes before the first sound would wait, until the engine refuses more of it.
    private let settle: (_ length: Int) -> Void
    /// Takes an error that happens while playing.
    private let report: (any Error) -> Void
    /// The rounds that the engine may still play, by the numbers that it knows them by.
    private var rounds: [UInt64: PracticeCore.Round] = [:]
    /// The numbers of the rounds that play again if the engine knows no next one.
    private var repeatingNumbers: Set<UInt64> = []
    /// The number of the round with which the player started, or nothing while it is silent.
    private var firstNumber: UInt64?
    /// How many rounds the engine had started when the first one of the player began to sound.
    private var firstCount: UInt64?
    /// Tells whether the first round goes on where the one before it was, so that the drummer hears no new start.
    private var isMoved: Bool = false
    /// The number of the round that the engine played when it was told to go on with the first one.
    private var formerNumber: UInt64?
    /// What the click counts.
    private var click: ClickTrack = .init(meters: [])
    /// The last place that the drummer heard.
    private var lastPosition: PracticeCore.Position = .zero

    /// The number of the round that the engine plays or starts next, or nothing while the player is silent.
    private var currentNumber: UInt64? {
        firstNumber.map { first in
            // Until the engine takes the first round, its position still belongs to what it played before.
            let playing: UInt64 = engine.position(atFrame: Double(engine.clock.frame)).roundIdentifier
            return rounds[playing] == nil ? first : max(playing, first)
        }
    }

    /// Creates a player.
    ///
    /// - Parameters:
    ///   - engine: An engine that has loaded the song of the rounds.
    ///   - wakeOutput: Makes sure that the device takes the sound.
    ///   - delay: Tells how long the sound needs to the ear of the drummer, in seconds.
    ///   - changeGain: Changes how much louder the recordings play, in decibels.
    ///   - settle: Lets the engine take what it was told within a number of samples if no device asks it for sound.
    ///   - report: Takes an error that happens while playing.
    init(
        engine: Engine,
        wakeOutput: @escaping () -> Void,
        delay: @escaping () -> TimeInterval,
        changeGain: @escaping (Double) -> Void,
        settle: @escaping (_ length: Int) -> Void,
        report: @escaping (any Error) -> Void
    ) {
        self.engine = engine
        self.wakeOutput = wakeOutput
        self.delay = delay
        self.changeGain = changeGain
        self.settle = settle
        self.report = report
    }

    /// Translates the state of the engine.
    private static func phase(of state: AudioEngine.Position.State) -> Moment.Phase {
        switch state {
        case .countIn(let beat, let count):
            .countIn(CountIn(beat: beat, beatCount: count))

        case .ended, .stopped:
            .stopped

        case .playing:
            .playing
        }
    }

    func play(_ round: PracticeCore.Round) {
        let next: AudioEngine.Round = numbered(round, repeats: false)
        begin(with: next.identifier, isMoved: false)
        wakeOutput()
        attempt { try engine.play(next, from: round.start.ticks) }
    }

    func move(to round: PracticeCore.Round, next: PracticeCore.Round?) {
        let rendered: AudioEngine.Position = engine.position(atFrame: Double(engine.clock.frame))
        let place: PracticeCore.Position = .init(ticks: Int(rendered.tick))
        // During a count-in, the place is the one to which it leads.
        guard firstNumber != nil, Self.phase(of: rendered.state) != .stopped,
            rounds[rendered.roundIdentifier] != nil,
            round.ranges.contains(where: { range in range.contains(place) })
        else {
            play(round)
            return
        }
        // The engine drops the round that would follow. If the new one ends before the app can tell another, it plays
        // again instead of a silence.
        let moved: AudioEngine.Round = numbered(round, repeats: next != nil)
        begin(with: moved.identifier, isMoved: true)
        formerNumber = rendered.roundIdentifier
        attempt { try engine.move(to: moved) }
    }

    func setNextRound(_ round: PracticeCore.Round?) {
        guard round == nil, let number: UInt64 = currentNumber, repeatingNumbers.contains(number),
            let current: PracticeCore.Round = rounds[number]
        else {
            let next: AudioEngine.Round? = round.map { round in numbered(round, repeats: true) }
            attempt { try engine.setNextRound(next) }
            return
        }
        // Without a next round, the current one would play again, so the engine gets it as one that ends.
        let last: AudioEngine.Round = numbered(current, repeats: false)
        attempt { try engine.move(to: last) }
    }

    func update(_ round: PracticeCore.Round) {
        // If the engine went on to other bars than the session, the end of the round brings both together again.
        guard let current: UInt64 = currentNumber, rounds[current]?.ranges == round.ranges else {
            return
        }
        rounds[current] = round
        attempt { try engine.setRate(round.tempoRatio) }
    }

    func setClick(_ click: ClickGrid) {
        self.click = EngineTranslation.track(click, between: self.click.between)
        attempt { try engine.setClickTrack(self.click) }
        settle(Self.settingLength)
    }

    func setOffset(_ offset: Double) {
        attempt { try engine.setBandOffset(seconds: offset) }
        settle(Self.settingLength)
    }

    func setGain(_ gain: Double) {
        changeGain(gain)
    }

    func replaceSong(with song: PracticeCore.Song, click: ClickGrid) {
        stop()
        lastPosition = .zero
        attempt {
            try engine.replaceSong(EngineTranslation.song(song, click: click))
            replacement = song
        }
        setClick(click)
        settle(Self.songLength)
    }

    /// Changes when the click also counts between the beats.
    func setOffbeats(_ between: ClickTrack.Between) {
        guard between != click.between else {
            return
        }
        click.between = between
        attempt { try engine.setClickTrack(click) }
    }

    /// Gives the engine the click of the song again after something else has used it.
    func restoreClick() {
        attempt { try engine.setClickTrack(click) }
    }

    func stop() {
        firstNumber = nil
        isMoved = false
        attempt { try engine.stop() }
    }

    func moment(at time: TimeInterval) -> Moment {
        guard let firstNumber: UInt64 else {
            return Moment(phase: .stopped, position: lastPosition, finishedRounds: 0, round: nil)
        }
        let heard: AudioEngine.Position = engine.position(
            atFrame: engine.frame(heardAt: time, delay: delay())
        )
        guard heard.roundIdentifier >= firstNumber,
            let round: PracticeCore.Round = rounds[heard.roundIdentifier]
        else {
            if isMoved, rounds[heard.roundIdentifier] != nil {
                // Until the sound of the new round arrives, the drummer still hears the one before.
                lastPosition = Position(ticks: Int(heard.tick))
                // If the one before ended first, the engine has dropped the new one, which ends there as well.
                let isOver: Bool = heard.state == .ended && heard.roundIdentifier == formerNumber
                return Moment(
                    phase: Self.phase(of: heard.state),
                    position: lastPosition,
                    finishedRounds: isOver ? 1 : 0,
                    round: isOver ? rounds[firstNumber] : nil
                )
            }
            // If the sound takes longer than before, the drummer can still hear a round that the player has forgotten.
            let start: PracticeCore.Position = rounds[firstNumber]?.start ?? lastPosition
            return Moment(phase: .starting, position: start, finishedRounds: 0, round: nil)
        }
        // When the sound begins to take longer, the drummer can hear the round before the first counted one again.
        let start: UInt64 = firstCount ?? heard.roundCount
        firstCount = start
        rounds = rounds.filter { entry in entry.key >= heard.roundIdentifier }
        repeatingNumbers = repeatingNumbers.filter { number in number >= heard.roundIdentifier }
        lastPosition = Position(ticks: Int(heard.tick))
        return Moment(
            phase: Self.phase(of: heard.state),
            position: lastPosition,
            finishedRounds: Int(max(heard.roundCount, start) - start) + (heard.state == .ended ? 1 : 0),
            round: round
        )
    }

    /// Counts the rounds from one with a number on.
    private func begin(with number: UInt64, isMoved: Bool) {
        firstNumber = number
        firstCount = nil
        self.isMoved = isMoved
    }

    /// Gives a round a new number and translates it for the engine.
    ///
    /// - Parameters:
    ///   - round: The round.
    ///   - repeats: Whether the round plays again if the app is too slow to tell the next one.
    /// - Returns: The round in the terms of the engine.
    private func numbered(_ round: PracticeCore.Round, repeats: Bool) -> AudioEngine.Round {
        Self.lastNumber += 1
        rounds[Self.lastNumber] = round
        if repeats {
            repeatingNumbers.insert(Self.lastNumber)
        }
        return AudioEngine.Round(
            identifier: Self.lastNumber,
            ranges: round.ranges.map { range in range.lowerBound.ticks..<range.upperBound.ticks },
            rate: round.tempoRatio,
            countInBeats: round.countInBeats,
            repeats: repeats
        )
    }

    /// Does something with the engine and reports its error.
    private func attempt(_ call: () throws -> Void) {
        do {
            try call()
        } catch {
            report(error)
        }
    }
}
