import Foundation
import Testing

@testable import ShedLight

/// Checks that the sound of a recording starts at the same moment in every format.
///
/// Encoders of MP3 and AAC put up to 50 ms of silence before the sound. If it stays, a compressed recording of the band
/// lies behind the recording of the drums in a WAV file.
@Suite("Start of a recording")
struct RecordingStartTests {
    /// The time of the click and the length of the sound before a program compressed it, in seconds.
    private static let clickTime: Double = 0.1
    private static let duration: Double = 0.2
    /// How far the clicks may lie apart, in seconds.
    private static let tolerance: Double = 0.002
    /// What the click exceeds and the noise of an encoder does not.
    private static let threshold: Float = 0.2

    /// Returns the time of the loudest sample in seconds.
    private static func clickTime(in recording: Recording) throws -> Double {
        let levels: [Float] = recording.left.map(abs)
        let peak: Float = try #require(levels.max())
        try #require(peak > threshold, "The recording holds no click, its loudest sample is \(peak)")
        return Double(try #require(levels.firstIndex(of: peak))) / Recording.sampleRate
    }

    /// Writes a time in milliseconds.
    private static func milliseconds(_ time: Double) -> String {
        Measurement(value: time, unit: UnitDuration.seconds).converted(to: .milliseconds).value
            .formatted(.number.precision(.fractionLength(2)))
    }

    @Test(
        "[SR-e7dd97/AK-hzzh] starts a compressed recording together with a WAV file of the same sound",
        arguments: ClickFile.allCases)
    func startsTogether(_ file: ClickFile) async throws {
        let folder: WorkFolder = try .init()
        let sound: [UInt8] = WAVFile.bytes(clicks: [Self.clickTime], duration: Self.duration)
        let original: Recording = try await .read(folder.write(sound, to: "Click.wav"))
        let compressed: Recording = try await .read(folder.write(file.bytes(), to: file.name))

        let delay: Double = try Self.clickTime(in: compressed) - Self.clickTime(in: original)

        #expect(
            abs(delay) < Self.tolerance,
            """
            The click of \(file) comes \(Self.milliseconds(delay)) ms after that of the WAV file, \
            and the recording lasts \(Self.milliseconds(compressed.duration)) ms \
            instead of \(Self.milliseconds(original.duration)) ms
            """
        )
    }
}
