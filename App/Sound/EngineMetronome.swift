import AudioEngine
import Foundation

/// A steady click that the engine makes in place of the song.
final class EngineMetronome: Metronome {
    /// The time between two clicks in seconds that is easy to tap along to.
    private static let pleasantDuration: TimeInterval = 0.6
    /// The speeds that the engine can play a song at.
    private static let rates: ClosedRange<Double> = 0.5...1.2
    /// The number of beats in a round of a song with a steady start.
    private static let usualBeatsPerRound: Int = 4
    /// The largest difference between two beats of the same length, in seconds.
    private static let tolerance: TimeInterval = 0.0001
    /// The number of the round, which no round of a song has.
    private static let roundIdentifier: UInt64 = .max

    private(set) var beatDuration: TimeInterval = pleasantDuration

    /// Makes the sound.
    private let engine: Engine
    /// The number of ticks in a beat.
    private let ticksPerBeat: Int
    /// Tells how long a number of beats from the start of the song lasts that the engine holds now, in seconds.
    private let songDuration: (_ beatCount: Int) -> TimeInterval
    /// Tells how long the sound needs to the device, in seconds.
    private let latency: () -> TimeInterval
    /// Prepares the engine and the device, and brings back the sound of the song.
    private let prepare: (_ isStarting: Bool) throws -> Void
    /// The number of rounds that the engine had started when the click began to sound.
    private var firstCount: UInt64?
    /// The number of beats in a round.
    private var beatsPerRound: Int = usualBeatsPerRound
    /// How long the first beat of the song lasts at its own tempo, in seconds.
    private var songBeatDuration: TimeInterval = pleasantDuration

    /// Prepares a click.
    ///
    /// - Parameters:
    ///   - engine: Makes the sound; it has loaded a song.
    ///   - ticksPerBeat: The number of ticks in a beat of each song.
    ///   - songDuration: Tells how long a number of beats from the start of the song lasts that the engine holds now,
    ///     in seconds.
    ///   - latency: Tells how long the sound needs to the device, in seconds.
    ///   - prepare: Prepares the engine and the device, and brings back the sound of the song.
    init(
        engine: Engine,
        ticksPerBeat: Int,
        songDuration: @escaping (_ beatCount: Int) -> TimeInterval,
        latency: @escaping () -> TimeInterval,
        prepare: @escaping (_ isStarting: Bool) throws -> Void
    ) {
        self.engine = engine
        self.ticksPerBeat = ticksPerBeat
        self.songDuration = songDuration
        self.latency = latency
        self.prepare = prepare
    }

    func start() -> Bool {
        firstCount = nil
        // The engine can have got another song since the last start.
        songBeatDuration = songDuration(1)
        // The click follows the tempo of the song. If it changes, only the first beat repeats, so that all are alike.
        let isSteady: Bool = (1...Self.usualBeatsPerRound).allSatisfy { count in
            abs(songDuration(count) - Double(count) * songBeatDuration) < Self.tolerance
        }
        beatsPerRound = isSteady ? Self.usualBeatsPerRound : 1
        let wish: Double = songBeatDuration / Self.pleasantDuration
        let rate: Double = min(max(wish, Self.rates.lowerBound), Self.rates.upperBound)
        beatDuration = songBeatDuration / rate
        do {
            try prepare(true)
            let round: AudioEngine.Round = .init(
                identifier: Self.roundIdentifier,
                ranges: [0..<beatsPerRound * ticksPerBeat],
                rate: rate,
                countInBeats: 0,
                repeats: true
            )
            try engine.play(round, from: 0)
            return true
        } catch {
            return false
        }
    }

    func stop() {
        // The next start of the song reports what goes wrong here.
        try? engine.stop()
        try? prepare(false)
    }

    func beats(at time: TimeInterval) -> Double? {
        let heard: AudioEngine.Position = engine.position(
            atFrame: engine.frame(heardAt: time, delay: latency())
        )
        guard heard.roundIdentifier == Self.roundIdentifier, heard.state == .playing else {
            return nil
        }
        let start: UInt64 = firstCount ?? heard.roundCount
        firstCount = start
        guard heard.roundCount >= start else {
            return nil
        }
        // The tempo can also change within the first beat, so its ticks do not tell how much of it is over.
        return Double(heard.roundCount - start) * Double(beatsPerRound) + heard.seconds / songBeatDuration
    }
}
