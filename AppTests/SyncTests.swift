import AudioEngine
import Foundation
import Testing

@testable import ShedLight

/// Checks how the app finds out how late the sound arrives.
@Suite("Match with sound")
struct SyncTests {
    /// A measurement with the delays that it kept.
    private final class Measurement {
        /// The delays that the app kept, from the first to the last one.
        private(set) var kept: [TimeInterval] = []
        /// Measures the delay.
        private(set) lazy var model: SyncModel = makeModel()

        /// Creates a measurement for a device with a delay of 120 milliseconds.
        private func makeModel() -> SyncModel {
            SyncModel(
                metronome: TestMetronome(),
                delay: 0.12,
                prepare: {
                    // No song plays.
                },
                save: { [weak self] delay in self?.kept.append(delay) }
            )
        }

        /// Starts the click and taps once for each number of seconds behind a click.
        func tap(late delays: [TimeInterval]) {
            model.tap(at: 0)
            tapOn(late: delays)
        }

        /// Taps once for each number of seconds behind a click that already sounds.
        func tapOn(late delays: [TimeInterval]) {
            let beat: TimeInterval = TestMetronome().beatDuration
            for (index, delay): (Int, TimeInterval) in delays.enumerated() {
                model.tap(at: Double(index + 1) * beat + delay)
            }
        }
    }

    /// The largest error of a delay that comes from the computing with fractions.
    private static let tolerance: TimeInterval = 0.001

    /// The measurement of the test.
    private let measurement: Measurement = .init()

    /// Returns a device that only the drummer hears.
    private static func headphones(_ identifier: String, isWireless: Bool) -> OutputDevice {
        OutputDevice(identifier: identifier, name: identifier, isWireless: isWireless, isSpeaker: false)
    }

    @Test(
        "measures from the taps",
        arguments: [
            // [SR-00f6b0/AK-b97h]
            (Array(repeating: 0.4, count: 5) + Array(repeating: 0.18, count: 8), 0.18),
            // [SR-00f6b0/AK-x3hp]
            (Array(repeating: 0.15, count: 7) + [0.4], 0.15),
            // [SR-00f6b0/AK-zdjy]
            (Array(repeating: 0.18, count: 3), 0.12),
            // [SR-00f6b0/AK-kdfx]
            (Array(repeating: 0.183, count: 4), 0.18),
            // [SR-00f6b0/AK-t0hy]
            (Array(repeating: -0.05, count: 8), -0.05)
        ]
    )
    func measures(delays: [TimeInterval], expected: TimeInterval) {
        measurement.tap(late: delays)

        #expect(abs(measurement.model.delay - expected) < Self.tolerance)
    }

    @Test("[SR-00f6b0/AK-b97h] keeps each new delay")
    func keepsDelay() throws {
        measurement.tap(late: Array(repeating: 0.4, count: 5) + Array(repeating: 0.18, count: 8))

        #expect(abs(try #require(measurement.kept.last) - 0.18) < Self.tolerance)
    }

    @Test(
        "[SR-f72da0/AK-b13m] [SR-f72da0/AK-tmt1] keeps a delay set by hand, but not a touch that changes nothing"
    )
    func followsFinger() {
        measurement.model.pull(to: 0.122)
        #expect(measurement.kept.isEmpty)

        measurement.model.pull(to: 0.147)

        #expect(measurement.kept.count == 1)
        #expect(measurement.kept.last == measurement.model.delay)
        #expect(abs(measurement.model.delay - 0.15) < Self.tolerance)
    }

    @Test(
        "[SR-f72da0/AK-vjqw] sets no delay beyond its limits by hand",
        arguments: [(-0.13, -0.1), (0.9, 0.5)]
    )
    func staysWithinLimits(wanted: TimeInterval, expected: TimeInterval) {
        measurement.model.pull(to: wanted)

        #expect(measurement.kept == [expected])
        #expect(measurement.model.delay == expected)
    }

    @Test("[SR-00f6b0/AK-hzgh] counts only the taps after the sound broke off")
    func startsAnew() {
        measurement.tap(late: Array(repeating: 0.4, count: 3))
        measurement.model.restart()
        #expect(measurement.model.isRunning)
        #expect(measurement.model.tapCount == 0)

        measurement.tapOn(late: Array(repeating: 0.18, count: 5))

        #expect(abs(measurement.model.delay - 0.18) < Self.tolerance)
    }

    @Test("[SR-00f6b0/AK-xcc5] uses the delay of another device")
    func changesDevice() {
        let delay: TimeInterval = 0.04
        measurement.tap(late: Array(repeating: 0.18, count: 8))
        measurement.model.changeDevice(delay: delay)

        #expect(measurement.model.delay == delay)
        #expect(measurement.model.tapCount == 0)
    }

    @Test(
        "[SR-00f6b0/AK-jzgs] clicks also for a drummer who hears no click in the song",
        arguments: [SoundLevel(value: 0), SoundLevel(value: 0.4, isMuted: true)]
    )
    func clicksAlways(click: SoundLevel) {
        let levels: Levels = SoundSettings(click: click).measurementLevels

        #expect(levels.click > 0)
        #expect(levels.band == 0)
        #expect(levels.drums == 0)
    }

    @Test("[SR-b25995/AK-dd2h] adds nothing for a device that was never measured")
    func startsWithoutDelay() {
        let device: OutputDevice = Self.headphones("receiver", isWireless: true)

        #expect(AppSettings.standard.extraDelay(of: device) == 0)
    }

    @Test("[SR-b25995/AK-v2c9] offers the measurement for a wireless device until it has a delay")
    func offersMeasurement() {
        let receiver: OutputDevice = Self.headphones("receiver", isWireless: true)
        let cable: OutputDevice = Self.headphones("cable", isWireless: false)
        var settings: AppSettings = .standard
        #expect(settings.isUnmatched(receiver))
        #expect(!settings.isUnmatched(cable))

        settings.delays[receiver.identifier] = 0
        #expect(!settings.isUnmatched(receiver))
    }

    @Test("[SR-b25995/AK-spkx] uses the delay of each device after a new start")
    func keepsDelays() throws {
        let folder: WorkFolder = try .init()
        var settings: AppSettings = .standard
        settings.delays = ["receiver": 0.18, "headphones": 0.04]
        try FileStore(folder: folder.url).save(settings: settings)

        let stored: AppSettings = try #require(try FileStore(folder: folder.url).settings())
        let delays: [TimeInterval] = ["receiver", "headphones"].map { name in
            stored.extraDelay(of: Self.headphones(name, isWireless: true))
        }
        #expect(delays == [0.18, 0.04])
    }
}
