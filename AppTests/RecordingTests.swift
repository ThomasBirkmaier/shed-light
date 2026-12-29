import Foundation
import Testing

@testable import ShedLight

/// Checks what each ear hears of a recording.
@Suite("Recording")
struct RecordingTests {
    /// The length of the recordings in seconds.
    private static let duration: Double = 0.1
    /// The number that stands for the loudest possible sound in a file, and how far a sample may be from its value.
    private static let fullScale: Float = 32_768
    private static let tolerance: Float = 1 / 10_000

    /// Tells whether an ear hears the samples of a file.
    private static func hears(_ samples: [Int16], in side: [Float]) -> Bool {
        side.count == samples.count
            && zip(side, samples).allSatisfy { heard, sample in
                abs(heard - Float(sample) / fullScale) < tolerance
            }
    }

    @Test("[SR-34a996/AK-u2cw] plays a recording with one channel on both sides")
    func fillsBothSides() async throws {
        let folder: WorkFolder = try .init()
        let samples: [Int16] = WAVFile.samples(ofNoise: Self.duration)
        let file: URL = try folder.write(WAVFile.bytes(of: samples), to: "Drums.wav")

        let recording: Recording = try await .read(file)

        #expect(Self.hears(samples, in: recording.left))
        #expect(Self.hears(samples, in: recording.right))
    }

    @Test("[SR-34a996/AK-u2cw] keeps the two sides of a recording apart")
    func keepsSides() async throws {
        let folder: WorkFolder = try .init()
        let left: [Int16] = WAVFile.samples(ofNoise: Self.duration)
        let right: [Int16] = left.reversed()
        let samples: [Int16] = zip(left, right).flatMap { pair in [pair.0, pair.1] }
        let file: URL = try folder.write(WAVFile.bytes(of: samples, channelCount: 2), to: "Song.wav")

        let recording: Recording = try await .read(file)

        #expect(Self.hears(left, in: recording.left))
        #expect(Self.hears(right, in: recording.right))
    }
}
