import Foundation

@testable import ShedLight

/// A click that starts at the time 0 and needs no sound.
final class TestMetronome: Metronome {
    let beatDuration: TimeInterval = 0.6
    /// Tells whether the click sounds.
    private(set) var isRunning: Bool = false

    func start() -> Bool {
        isRunning = true
        return true
    }

    func stop() {
        isRunning = false
    }

    func beats(at time: TimeInterval) -> Double? {
        isRunning ? time / beatDuration : nil
    }
}
