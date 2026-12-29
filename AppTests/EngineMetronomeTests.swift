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
        var song: Song = try Self.song(secondsPerBeat: 0.5)
        let metronome: EngineMetronome = studio.makeMetronome { song }
        for duration: Double in [0.5, 1] {
            song = try Self.song(secondsPerBeat: duration)
            _ = try studio.open(song)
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

    @Test(
        "[SR-00f6b0/AK-ssrq] clicks steadily for a song whose tempo changes in its first beats",
        arguments: [0.5, 1, 2]
    )
    func staysSteady(beatsBefore: Double) throws {
        let quarter: Int = PracticeCore.Position.ticksPerQuarter
        let change: PracticeCore.Position = .init(ticks: Int(beatsBefore * Double(quarter)))
        let steady: Song = try Self.song(secondsPerBeat: 1)
        let score: Score = .init(
            notes: steady.notes,
            tempoChanges: [
                TempoChange(position: .zero, microsecondsPerQuarter: 1_000_000),
                TempoChange(position: change, microsecondsPerQuarter: 500_000)
            ],
            meterChanges: [],
            markers: [],
            source: .unknown
        )
        let song: Song = .init(
            file: score, placement: .unmeasured, audioDuration: nil, edits: .unchanged
        )
        _ = try studio.open(song)
        let metronome: EngineMetronome = studio.makeMetronome { song }
        #expect(metronome.start())
        for _: Int in 0..<10 {
            studio.advance()
        }
        let start: TimeInterval = studio.time
        let first: Double = try #require(metronome.beats(at: start))

        for _: Int in 0..<400 {
            studio.advance()
            let beats: Double = try #require(metronome.beats(at: studio.time))
            let expected: Double = (studio.time - start) / metronome.beatDuration
            #expect(abs(beats - first - expected) < Self.tolerance)
        }
    }
}
