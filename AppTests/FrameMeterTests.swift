import Foundation
import Testing

@testable import ShedLight

/// Checks how the app counts pictures that come late.
@Suite("Frame meter")
struct FrameMeterTests {
    /// The time between two pictures of a display with 120 pictures per second.
    private static let interval: TimeInterval = 1 / 120

    @Test("[SR-bce1e8/AK-j19w] counts the pictures that the display leaves out")
    func countsLatePictures() {
        var meter: FrameMeter = .init()
        for index: Int in [0, 1, 2, 5, 6] {
            meter.add(time: Double(index) * Self.interval, interval: Self.interval)
        }

        #expect(meter.frameCount == 4)
        #expect(meter.lateCount == 2)
    }

    @Test("[SR-bce1e8/AK-hmyq] does not count the time in which the song stood still")
    func leavesBreaksOut() {
        var meter: FrameMeter = .init()
        meter.add(time: 0, interval: Self.interval)
        meter.add(time: Self.interval, interval: Self.interval)
        meter.pause()
        meter.add(time: 0.5, interval: Self.interval)
        meter.add(time: 0.5 + Self.interval, interval: Self.interval)

        #expect(meter.lateCount == 0)
        #expect(Int(meter.framesPerSecond.rounded()) == 120)
    }
}
