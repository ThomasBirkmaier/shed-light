import Foundation
import QuartzCore

/// Calls a view for every frame of the display.
final class FrameClock: NSObject {
    /// The number of frames per second of the slowest display.
    private static let leastFrames: Float = 60
    /// The number of frames per second of the fastest display.
    private static let mostFrames: Float = 120
    /// The number of frames per second: as many as the display can show.
    private static let frameRates: CAFrameRateRange = .init(
        minimum: leastFrames,
        maximum: mostFrames,
        preferred: mostFrames
    )

    /// Takes the time at which the next frame appears, on the clock of the display, and the time between two frames.
    private let show: (TimeInterval, TimeInterval) -> Void
    /// Wakes the clock.
    private var link: CADisplayLink?

    /// Creates a clock that stands still.
    init(show: @escaping (TimeInterval, TimeInterval) -> Void) {
        self.show = show
        super.init()
    }

    /// Starts or stops the clock; it must not run for a view without a window, because it keeps itself alive.
    func setRunning(_ isRunning: Bool) {
        link?.invalidate()
        link = nil
        guard isRunning else {
            return
        }
        let new: CADisplayLink = .init(target: self, selector: #selector(showFrame))
        new.preferredFrameRateRange = Self.frameRates
        new.add(to: .main, forMode: .common)
        link = new
    }

    /// Hands a frame on.
    @objc
    private func showFrame(_ link: CADisplayLink) {
        show(link.targetTimestamp, link.targetTimestamp - link.timestamp)
    }
}
