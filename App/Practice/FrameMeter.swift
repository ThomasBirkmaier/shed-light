import Foundation

/// Counts how many pictures of the notes came late while the song played.
struct FrameMeter: Equatable {
    /// How much longer than planned a picture may stand before the next one counts as late.
    private static let patience: Double = 1.5
    /// The longest time between two pictures; a longer one means that the notes were not on the screen.
    private static let longestGap: TimeInterval = 1

    /// The number of pictures.
    private(set) var frameCount: Int = 0
    /// The number of pictures that the display left out, because they were not ready in time.
    private(set) var lateCount: Int = 0
    /// The time from the first to the last picture in seconds, without the breaks.
    private(set) var duration: TimeInterval = 0
    /// The time of the picture before, or nothing after a break.
    private var last: TimeInterval?

    /// The number of pictures in a second.
    var framesPerSecond: Double { duration > 0 ? Double(frameCount) / duration : 0 }

    /// Counts a picture.
    ///
    /// - Parameters:
    ///   - time: The time at which the picture appears.
    ///   - interval: The time after which the display can show the next one.
    mutating func add(time: TimeInterval, interval: TimeInterval) {
        defer { last = time }
        guard let last: TimeInterval, interval > 0, time > last, time - last < Self.longestGap else {
            return
        }
        frameCount += 1
        duration += time - last
        if time - last > interval * Self.patience {
            lateCount += Int(((time - last) / interval).rounded()) - 1
        }
    }

    /// Starts a break, so that the time until the next picture does not count.
    mutating func pause() {
        last = nil
    }
}
