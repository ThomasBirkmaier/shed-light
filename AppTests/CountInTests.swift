import PracticeCore
import Testing

@testable import ShedLight

/// Checks what a drummer hears who changes something during the count-in or right after it.
@Suite("Count-in")
struct CountInTests {
    /// The engine, with the delay of a cable.
    private let studio: SilentStudio
    /// What the screens show of the song that comes with the app.
    private let model: PracticeModel

    /// Opens the song.
    init() throws {
        studio = try SilentStudio(delay: 0.02)
        model = try studio.open(
            Song(file: DemoSong.score, placement: .unmeasured, audioDuration: nil, edits: .unchanged)
        )
    }

    /// Returns the beat of the count-in that the drummer hears, or nothing if none sounds.
    private func beat() throws -> Int? {
        guard case .countIn(let countIn) = try studio.moment().phase else {
            return nil
        }
        return countIn.beat
    }

    @Test(
        "[SR-59e853/AK-sfxh] counts on if the drummer releases or moves the marked bars meanwhile",
        arguments: [PracticeAction.releaseLoop, .moveMarking(6..<12), .moveMarking(5..<8)]
    )
    func countsOn(action: PracticeAction) throws {
        model.set(\.countInBars, to: 2)
        model.send(.loopBars(6..<8))
        model.send(.togglePlayback)
        for _: Int in 0..<2_000 where try beat() != 6 {
            studio.run(for: 0.01, following: model)
        }
        model.send(action)

        var beats: [Int] = []
        for _: Int in 0..<2_000 where !model.follow(at: studio.time).isSounding {
            if let beat: Int = try beat(), beat != beats.last {
                beats.append(beat)
            }
            studio.run(for: 0.01, following: model)
        }
        #expect(beats == [6, 7, 8])
        #expect(try studio.moment().position < model.session.song.practiceBars[7].range.lowerBound)
        #expect(try studio.moment().position >= model.session.song.practiceBars[6].range.lowerBound)
    }

    @Test("[SR-79280c/AK-kwy0] goes on at the exact place also right after the count-in")
    func goesOnAfterCountIn() {
        model.set(\.countInBars, to: 1)
        model.send(.togglePlayback)
        for _: Int in 0..<2_000 where !model.follow(at: studio.time).isSounding {
            studio.advance()
        }
        studio.run(for: 0.05, following: model)
        let place: PracticeCore.Position = .init(ticks: 100_000)
        model.handle(.scrub(place))
        #expect(model.shown.position == place)
        model.handle(.endScrub)

        #expect(model.session.round.start == place)
        #expect(model.session.round.countInBeats == 0)
    }
}
