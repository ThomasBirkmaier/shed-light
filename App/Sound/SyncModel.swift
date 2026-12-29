import Foundation
import Observation

/// Measures how much later than the system knows the sound arrives: the drummer taps along to a steady click.
@Observable
final class SyncModel {
    /// The number of taps that a measurement needs.
    static let neededTaps: Int = 8
    /// The delays that a drummer can set, in seconds.
    static let range: ClosedRange<TimeInterval> = shortestDelay...longestDelay
    /// The step by which a drummer corrects the delay, in seconds.
    static let step: TimeInterval = 0.01

    /// The number of beats after which the blocks start again.
    static let beatsPerBar: Int = 4

    /// The shortest delay that a drummer can set, in seconds; the system may count too much.
    private static let shortestDelay: TimeInterval = -0.1
    /// The longest delay that a drummer can set, in seconds.
    private static let longestDelay: TimeInterval = 0.5
    /// The part of a beat for which its block is light.
    private static let lightShare: Double = 0.2
    /// The smallest number of taps that give a delay.
    private static let fewestTaps: Int = 4
    /// How much of a beat a tap can come before its click.
    private static let earliestTap: Double = 0.17

    /// How much later than the system knows the sound arrives, in seconds.
    private(set) var delay: TimeInterval
    /// The number of taps so far, at most as many as the measurement needs.
    private(set) var tapCount: Int = 0
    /// Tells whether the click sounds.
    private(set) var isRunning: Bool = false

    /// The delays that the last taps gave.
    @ObservationIgnored private var taps: [TimeInterval] = []
    /// Makes the click.
    @ObservationIgnored private let metronome: any Metronome
    /// Makes room for the click.
    @ObservationIgnored private let prepare: () -> Void
    /// Keeps a new delay.
    @ObservationIgnored private let save: (TimeInterval) -> Void

    /// Prepares a measurement.
    ///
    /// - Parameters:
    ///   - metronome: Makes the click.
    ///   - delay: The delay that holds so far, in seconds.
    ///   - prepare: Makes room for the click, so that no song plays along.
    ///   - save: Keeps a new delay.
    init(
        metronome: any Metronome,
        delay: TimeInterval,
        prepare: @escaping () -> Void,
        save: @escaping (TimeInterval) -> Void
    ) {
        self.metronome = metronome
        self.delay = delay
        self.prepare = prepare
        self.save = save
    }

    /// Returns the nearest delay that a drummer can set.
    private static func allowed(_ delay: TimeInterval) -> TimeInterval {
        let rounded: TimeInterval = (delay / step).rounded() * step
        return min(max(rounded, range.lowerBound), range.upperBound)
    }

    /// Starts the click, or takes a tap at a time on the clock of the display.
    func tap(at time: TimeInterval) {
        guard isRunning else {
            start()
            return
        }
        guard let beats: Double = metronome.beats(at: time), beats > 1 - Self.earliestTap else {
            return
        }
        // A tap lies behind its click by what the system does not know about the way of the sound.
        let late: Double = (beats + Self.earliestTap).truncatingRemainder(dividingBy: 1) - Self.earliestTap
        taps = (taps + [late * metronome.beatDuration]).suffix(Self.neededTaps)
        tapCount = min(tapCount + 1, Self.neededTaps)
        guard taps.count >= Self.fewestTaps else {
            return
        }
        let middle: ArraySlice<TimeInterval> = taps.sorted().dropFirst().dropLast()
        set(middle.reduce(0, +) / Double(middle.count))
    }

    /// Sets the delay by hand.
    func set(_ delay: TimeInterval) {
        self.delay = Self.allowed(delay)
        save(self.delay)
    }

    /// Follows a finger on the bar; as long as it changes nothing, it does not count as a measurement.
    func pull(to delay: TimeInterval) {
        if Self.allowed(delay) != self.delay {
            set(delay)
        }
    }

    /// Tells which of the four beats of a bar the drummer hears at a time, or nothing between two clicks.
    func beat(at time: TimeInterval) -> Int? {
        guard isRunning, let beats: Double = metronome.beats(at: time - delay), beats >= 0 else {
            return nil
        }
        return beats.truncatingRemainder(dividingBy: 1) < Self.lightShare
            ? Int(beats) % Self.beatsPerBar : nil
    }

    /// Starts a measurement that runs anew after its click broke off, because the taps so far no longer fit.
    func restart() {
        guard isRunning else {
            return
        }
        stop()
        start()
    }

    /// Goes on with another device that has its own delay.
    func changeDevice(delay: TimeInterval) {
        self.delay = delay
        restart()
    }

    /// Starts the click without any taps.
    private func start() {
        prepare()
        taps = []
        tapCount = 0
        isRunning = metronome.start()
    }

    /// Stops the click.
    func stop() {
        guard isRunning else {
            return
        }
        isRunning = false
        metronome.stop()
    }
}
