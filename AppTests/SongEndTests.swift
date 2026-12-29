import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks what the drummer hears if a change comes shortly before the end of a song.
@Suite("End of a song")
struct SongEndTests {
    /// The number of bars of the song.
    nonisolated private static let barCount: Int = 2

    /// A short song, so that its end comes soon.
    private let song: Song

    /// Prepares the song.
    init() throws {
        song = Song(
            file: try MIDIImporter(drumMap: .generalMIDI)
                .score(from: MIDIFile.bytes(bars: Self.barCount, keys: [])),
            placement: .unmeasured,
            audioDuration: nil,
            edits: .unchanged
        )
    }

    /// Plays the last bar until the drummer hears a place shortly before the end of the song.
    ///
    /// - Parameters:
    ///   - early: The time between this place and the end, in seconds.
    ///   - studio: Makes the sound.
    /// - Returns: What the screens show.
    /// - Throws: The error of an engine that cannot take the song.
    private func play(until early: TimeInterval, with studio: SilentStudio) throws -> PracticeModel {
        let model: PracticeModel = try studio.open(song)
        model.send(.goTo(try #require(song.practiceBars.last).range.lowerBound))
        model.send(.togglePlayback)
        let goal: TimeInterval = song.tempoMap.seconds(at: song.end) - early
        while model.session.isPlaying, song.tempoMap.seconds(at: model.place) < goal {
            studio.advance()
            _ = model.follow(at: studio.time)
        }
        return model
    }

    @Test(
        "[SR-619df8/AK-kwxr] plays on if the drummer wants something to repeat in the last moment",
        arguments: [0.02, 0.25],
        [.loopBars(0..<barCount), .loopBars((barCount - 1)..<barCount), nil] as [PracticeAction?]
    )
    func playsOn(delay: TimeInterval, action: PracticeAction?) throws {
        for early: Int in stride(from: 10, through: 280, by: 10) {
            let studio: SilentStudio = try .init(delay: delay)
            let model: PracticeModel = try play(until: Double(early) / 1_000, with: studio)
            #expect(model.session.isPlaying)
            if let action: PracticeAction {
                model.send(action)
            } else {
                model.set(\.repetition, to: .song)
            }
            studio.run(for: 1, following: model)

            #expect(model.session.isPlaying)
            #expect(model.follow(at: studio.time).isSounding, "\(early) milliseconds before the end")
            #expect(try studio.moment().round?.ranges == model.session.round.ranges)
        }
    }

    @Test("[SR-c1ab85/AK-xxfw] is over if the drummer releases the last bar in the last moment")
    func endsReleasedLoop() throws {
        for early: Int in stride(from: 10, through: 280, by: 10) {
            let studio: SilentStudio = try .init(delay: 0.25)
            let model: PracticeModel = try play(until: Double(early) / 1_000, with: studio)
            model.send(.loopBars((Self.barCount - 1)..<Self.barCount))
            model.send(.releaseLoop)
            studio.run(for: 5, following: model)

            #expect(!model.session.isPlaying, "\(early) milliseconds before the end")
        }
    }

    @Test(
        "[SR-c1ab85/AK-wvcp] is silent after the end of a song that no longer repeats",
        arguments: [1, 2, 3]
    )
    func endsInSilence(pass: Int) throws {
        let studio: SilentStudio = try .init(delay: 0.25)
        let model: PracticeModel = try studio.open(song)
        model.set(\.repetition, to: .song)
        model.send(.togglePlayback)
        let length: TimeInterval = song.tempoMap.seconds(at: song.end)
        studio.run(for: (Double(pass) - 0.5) * length, following: model)
        model.set(\.repetition, to: .off)
        studio.run(for: length / 2, following: model)
        let start: TimeInterval = studio.time
        studio.run(for: 1, following: model)

        #expect(!model.session.isPlaying)
        #expect(studio.lastSound < start)
    }
}
