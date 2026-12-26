import Foundation
import PracticeCore
import Testing

@testable import ShedLoop

/// Checks how the practice session and the engine stay together, although the drummer hears everything late.
@Suite("Engine player")
struct EnginePlayerTests {
    /// The engine, with the delay of wireless headphones.
    private let studio: SilentStudio
    /// The song that comes with the app.
    private let song: Song = .init(score: DemoSong.score, audioDuration: nil, edits: .unchanged)

    /// Prepares the engine.
    init() throws {
        let delay: TimeInterval = 0.25
        studio = try SilentStudio(delay: delay)
    }

    /// Opens the song and starts its first fill in a loop without a count-in.
    private func openLoop() throws -> PracticeModel {
        let model: PracticeModel = try studio.open(song)
        let fill: Spot = try #require(song.spots.first { spot in spot.kind == .fill })
        model.send(.selectSpot(fill.id))
        model.set(\.leadBars, to: 0)
        model.set(\.tailBars, to: 0)
        model.send(.togglePlayback)
        return model
    }

    /// Lets time pass until the drummer hears a place of the song.
    private func waitForSound(of model: PracticeModel) {
        for _: Int in 0..<400 where model.follow(at: studio.time).phase != .playing {
            studio.advance()
        }
    }

    @Test("keeps a song running that comes after another one")
    func startsSecondSong() throws {
        let first: PracticeModel = try studio.open(song)
        first.send(.togglePlayback)
        studio.run(for: 4, following: first)
        first.stop()

        let second: PracticeModel = try studio.open(song)
        second.send(.togglePlayback)
        studio.run(for: 4, following: second)

        #expect(second.session.isPlaying)
        #expect(second.follow(at: studio.time).phase == .playing)
        #expect(studio.errors.isEmpty)
    }

    @Test("takes a step at any moment of a round, also while the next one plays already unheard")
    func takesStep() throws {
        for moment: Double in stride(from: 0, to: 3, by: 0.1) {
            let model: PracticeModel = try openLoop()
            model.send(.setTempo(100))
            waitForSound(of: model)
            studio.run(for: moment, following: model)
            model.send(.confirm)
            studio.run(for: 8, following: model)

            #expect(model.session.isPlaying)
            #expect(model.session.stage != .fill)
            #expect(model.follow(at: studio.time).round?.ranges == model.session.round.ranges)
            model.stop()
        }
        #expect(studio.errors.isEmpty)
    }

    @Test("[SR-4198c2/AK-hdy5] plays at a tempo that the drummer sets before the first sound")
    func takesEarlyTempo() throws {
        let model: PracticeModel = try studio.open(song)
        model.send(.togglePlayback)
        model.send(.stepTempo(-4))
        let tempo: Int = model.session.tempo
        waitForSound(of: model)
        let start: PracticeCore.Position = model.follow(at: studio.time).position
        studio.run(for: 2, following: model)
        let end: PracticeCore.Position = model.follow(at: studio.time).position

        let seconds: Double = song.tempoMap.seconds(at: end) - song.tempoMap.seconds(at: start)
        #expect(tempo < 100)
        #expect(abs(seconds / 2 - Double(tempo) / 100) < 0.02)
    }

    @Test("goes back to the start when the drummer stops in the count-in after the end of the song")
    func stopsAfterEnd() throws {
        let model: PracticeModel = try studio.open(song)
        model.set(\.repeatsSong, to: true)
        model.set(\.countIn, to: .everyRound)
        let end: PracticeCore.Position = try #require(song.practiceBars.last).range.lowerBound
        model.send(.goTo(end))
        model.send(.togglePlayback)
        waitForSound(of: model)
        for _: Int in 0..<400 where model.follow(at: studio.time).phase == .playing {
            studio.advance()
        }
        #expect(model.session.isPlaying)
        model.send(.togglePlayback)

        #expect(!model.session.isPlaying)
        #expect(model.session.position == .zero)
    }

    @Test("counts rounds that passed unseen only once")
    func forgetsUnseenRounds() throws {
        let model: PracticeModel = try openLoop()
        model.set(\.automation, to: .faster)
        waitForSound(of: model)
        let tempo: Int = model.session.tempo
        for _: Int in 0..<6_000 {
            studio.advance()
        }
        studio.run(for: 0.1, following: model)

        #expect(model.session.isPlaying)
        #expect(model.session.tempo <= tempo + Tempo.step)
    }

    @Test("[SR-85dd82/AK-z279] sounds none of the strokes", arguments: [0, 1])
    func leavesOutStrokes(click: Double) throws {
        let model: PracticeModel = try studio.open(song)
        try studio.apply(SoundSettings(band: 1, click: click))
        // The engine takes the levels with its next samples.
        studio.advance()
        model.send(.togglePlayback)
        studio.run(for: 8, following: model)

        #expect(model.follow(at: studio.time).phase == .playing)
        #expect((studio.peak > 0) == (click > 0))
    }
}
