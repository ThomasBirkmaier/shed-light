import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks the steady click that measures how late the sound arrives.
@Suite("Steady click")
struct EngineMetronomeTests {
    /// The largest error of a number of beats that comes from the computing with fractions.
    private static let tolerance: Double = 0.01

    /// Makes the sound.
    private let studio: SilentStudio

    /// Prepares the engine.
    init() throws { studio = try SilentStudio(delay: 0) }

    /// Creates a song of 8 bars.
    private static func song(secondsPerBeat: Double) throws -> Song {
        let file: [UInt8] = MIDIFile.bytes(bars: 8, keys: [], rests: [], secondsPerBeat: secondsPerBeat)
        return Song(
            file: try MIDIImporter(drumMap: .generalMIDI).score(from: file),
            placement: .unmeasured,
            audioDuration: nil,
            edits: .unchanged
        )
    }

    @Test("[SR-00f6b0/AK-w34t] counts the beats that sound also after a song with another tempo has come")
    func followsSong() throws {
        var secondsPerBeat: Double = 0.5
        let metronome: EngineMetronome = studio.makeMetronome { secondsPerBeat }
        for duration: Double in [secondsPerBeat, 1] {
            secondsPerBeat = duration
            _ = try studio.open(try Self.song(secondsPerBeat: duration))
            #expect(metronome.start())
            for _: Int in 0..<100 {
                studio.advance()
            }
            let start: TimeInterval = studio.time
            let first: Double = try #require(metronome.beats(at: start))
            for _: Int in 0..<300 {
                studio.advance()
            }
            let last: Double = try #require(metronome.beats(at: studio.time))

            let expected: Double = (studio.time - start) / metronome.beatDuration
            #expect(abs(last - first - expected) < Self.tolerance)
        }
    }
}
