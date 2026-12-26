import AudioEngine
import Foundation

/// A steady click that the engine makes in place of the song.
final class EngineMetronome: Metronome {
    /// The time between two clicks in seconds that is easy to tap along to.
    private static let pleasantDuration: TimeInterval = 0.6
    /// The speeds that the engine can play a song at.
    private static let rates: ClosedRange<Double> = 0.5...1.2
    /// The number of beats in a round.
    private static let beatsPerRound: Int = 4
    /// The number of the round, which no round of a song has.
    private static let roundIdentifier: UInt64 = .max

    let beatDuration: TimeInterval

    /// Makes the sound.
    private let engine: Engine
    /// The number of ticks in a beat.
    private let ticksPerBeat: Int
    /// How fast the engine plays the song.
    private let rate: Double
    /// Tells how long the sound needs to the device, in seconds.
    private let latency: () -> TimeInterval
    /// Prepares the engine and the device, and brings back the sound of the song.
    private let prepare: (_ isStarting: Bool) throws -> Void
    /// The number of rounds that the engine had started when the click began to sound.
    private var firstCount: UInt64?

    /// Prepares a click.
    ///
    /// - Parameters:
    ///   - engine: Makes the sound; it has loaded a song.
    ///   - ticksPerBeat: The number of ticks in a beat of the song.
    ///   - beatDuration: The length of the first beat of the song in seconds.
    ///   - latency: Tells how long the sound needs to the device, in seconds.
    ///   - prepare: Prepares the engine and the device, and brings back the sound of the song.
    init(
        engine: Engine,
        ticksPerBeat: Int,
        beatDuration: TimeInterval,
        latency: @escaping () -> TimeInterval,
        prepare: @escaping (_ isStarting: Bool) throws -> Void
    ) {
        self.engine = engine
        self.ticksPerBeat = ticksPerBeat
        self.latency = latency
        self.prepare = prepare
        let wish: Double = beatDuration / Self.pleasantDuration
        rate = min(max(wish, Self.rates.lowerBound), Self.rates.upperBound)
        self.beatDuration = beatDuration / rate
    }

    func start() -> Bool {
        firstCount = nil
        do {
            try prepare(true)
            let round: AudioEngine.Round = .init(
                identifier: Self.roundIdentifier,
                ranges: [0..<Self.beatsPerRound * ticksPerBeat],
                rate: rate,
                countInBeats: 0,
                playsDrums: false,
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
        return Double(heard.roundCount - start) * Double(Self.beatsPerRound) + heard.tick
            / Double(ticksPerBeat)
    }
}
