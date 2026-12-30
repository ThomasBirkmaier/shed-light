import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks how the practice session and the engine stay together, although the drummer hears everything late.
@Suite("Engine player")
struct EnginePlayerTests {
    /// The engine, with the delay of wireless headphones.
    private let studio: SilentStudio
    /// The song that comes with the app.
    private let song: Song = .init(
        file: DemoSong.score,
        placement: .unmeasured,
        audioDuration: nil,
        edits: .unchanged
    )

    /// Prepares the engine.
    init() throws {
        let delay: TimeInterval = 0.25
        studio = try SilentStudio(delay: delay)
    }

    /// Finds out when the drummer hears the start of the loop for the third time.
    private static func startOfThirdRound() throws -> TimeInterval {
        let other: Self = try .init()
        other.waitForSound(of: try other.openLoop())
        while try other.studio.moment().finishedRounds < 2 {
            other.studio.advance()
        }
        return other.studio.time
    }

    /// Opens the song and repeats its first fill without a count-in.
    private func openLoop() throws -> PracticeModel {
        let model: PracticeModel = try studio.open(song)
        model.send(.loopBars(3..<4))
        model.send(.togglePlayback)
        return model
    }

    /// Lets time pass until the drummer hears a place of the song.
    private func waitForSound(of model: PracticeModel) {
        for _: Int in 0..<400 where !model.follow(at: studio.time).isSounding {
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
        #expect(second.follow(at: studio.time).isSounding)
        #expect(studio.errors.isEmpty)
    }

    @Test("[SR-619df8/AK-bfbh] takes a step at any moment, also while the next round plays already unheard")
    func takesStep() throws {
        for moment: Double in stride(from: 0, to: 3, by: 0.1) {
            let model: PracticeModel = try openLoop()
            waitForSound(of: model)
            studio.run(for: moment, following: model)
            model.send(.selectSection(0))
            studio.run(for: 0.1, following: model)
            // The section starts at the first bar, but the music goes on at its place.
            #expect(model.follow(at: studio.time).isSounding)
            #expect(try studio.moment().position >= song.practiceBars[3].range.lowerBound)
            studio.run(for: 8, following: model)

            #expect(model.session.isPlaying)
            #expect(try studio.moment().round?.ranges == model.session.round.ranges)
            model.stop()
        }
        #expect(studio.errors.isEmpty)
    }

    @Test("[SR-6f2657/AK-xmt1] stays in the loop if the sound moves to headphones that play later")
    func takesLongerDelay() throws {
        let model: PracticeModel = try openLoop()
        // The app does not look before the loop has begun again twice.
        let start: TimeInterval = try Self.startOfThirdRound()
        while studio.time < start {
            studio.advance()
        }
        #expect(model.follow(at: studio.time).isSounding)

        studio.delay += 0.2
        #expect(model.follow(at: studio.time).isSounding)
        #expect(song.practiceBars[3].range.contains(model.session.position))
        #expect(model.session.isPlaying)
    }

    @Test("[SR-00f6b0/AK-w34t] knows the song that the engine plays after its notes have moved")
    func knowsReplacement() throws {
        let model: PracticeModel = try studio.open(song)
        #expect(studio.replacement == nil)

        model.send(.moveStrokes(.bars(1)))
        #expect(studio.replacement == model.session.song)
        #expect(studio.replacement != song)
    }

    @Test("[SR-4198c2/AK-hdy5] plays at a tempo that the drummer sets before the first sound")
    func takesEarlyTempo() throws {
        let model: PracticeModel = try studio.open(song)
        model.send(.togglePlayback)
        model.send(.stepTempo(-4))
        let ratio: Double = model.session.tempoRatio
        waitForSound(of: model)
        let start: PracticeCore.Position = try studio.moment().position
        studio.run(for: 2, following: model)
        let end: PracticeCore.Position = try studio.moment().position

        let seconds: Double = song.tempoMap.seconds(at: end) - song.tempoMap.seconds(at: start)
        #expect(ratio < 1)
        #expect(abs(seconds / 2 - ratio) < 0.02)
    }

    @Test("[SR-c1ab85/AK-x21k] goes from the end of a song that repeats to its start without a silence")
    func repeatsSong() throws {
        let model: PracticeModel = try studio.open(song)
        model.set(\.repetition, to: .song)
        model.set(\.countInBars, to: 1)
        let end: PracticeCore.Position = try #require(song.practiceBars.last).range.lowerBound
        model.send(.goTo(end))
        model.send(.togglePlayback)
        waitForSound(of: model)

        var isSounding: Bool = true
        for _: Int in 0..<400 where try studio.moment().position >= end {
            studio.advance()
            isSounding = model.follow(at: studio.time).isSounding && isSounding
        }

        #expect(isSounding)
        #expect(try studio.moment().position < end)
    }

    @Test("[SR-95bed6/AK-w6hc] tells the app when the whole song is over, and not when a loop starts again")
    func tellsEnd() throws {
        let model: PracticeModel = try studio.open(song)
        var endCount: Int = 0
        model.songEnded = { endCount += 1 }
        let barCount: Int = song.practiceBars.count
        model.send(.loopBars((barCount - 1)..<barCount))
        model.send(.togglePlayback)
        studio.run(for: 8, following: model)
        #expect(endCount == 0)

        model.send(.releaseLoop)
        studio.run(for: 8, following: model)

        #expect(endCount == 1)
        #expect(!model.session.isPlaying)
    }

    @Test("[SR-619df8/AK-g6mc] plays on without a gap when the bars of the loop change")
    func movesWithoutGap() throws {
        let model: PracticeModel = try studio.open(song)
        model.send(.loopBars(0..<4))
        model.send(.togglePlayback)
        waitForSound(of: model)

        for count: Int in [8, 3, 5, 2, 6] {
            let start: PracticeCore.Position = try studio.moment().position
            let time: TimeInterval = studio.time
            model.send(.loopBars(0..<count))
            studio.run(for: 0.5, following: model)
            let end: PracticeCore.Position = try studio.moment().position
            let played: Double = song.tempoMap.seconds(at: end) - song.tempoMap.seconds(at: start)

            #expect(abs(played - (studio.time - time)) < 0.001)
            #expect(try studio.moment().round?.ranges == model.session.round.ranges)
        }
        #expect(studio.errors.isEmpty)
    }

    @Test("[SR-6f2657/AK-xmt1] stays in the loop when the sound suddenly needs longer to the ear")
    func staysInLoop() throws {
        studio.delay = 0.01
        let model: PracticeModel = try openLoop()
        let loop: PositionRange = model.session.loop
        waitForSound(of: model)
        var last: PracticeCore.Position = .zero
        while model.place >= last {
            last = model.place
            studio.run(for: 0.01, following: model)
        }
        studio.delay = 0.2

        for _: Int in 0..<30 {
            studio.run(for: 0.01, following: model)
            #expect(loop.contains(try studio.moment().position))
        }
    }

    @Test("[SR-6f2657/AK-qfj3] stands still while the device takes no sound")
    func waitsForDevice() throws {
        let model: PracticeModel = try studio.open(song)
        model.send(.togglePlayback)
        waitForSound(of: model)
        studio.run(for: 1, following: model)
        let start: Double = song.tempoMap.seconds(at: try studio.moment().position)

        studio.pause(for: 1, following: model)
        let first: PracticeCore.Position = try studio.moment().position
        studio.pause(for: 3, following: model)

        #expect(try studio.moment().position == first)
        #expect(song.tempoMap.seconds(at: first) - start < studio.delay + 0.21)
    }

    @Test("[SR-aa618d/AK-v1s9] goes on after rounds that passed unseen")
    func goesOnAfterUnseenRounds() throws {
        let model: PracticeModel = try openLoop()
        waitForSound(of: model)
        for _: Int in 0..<6_000 {
            studio.advance()
        }
        studio.run(for: 0.1, following: model)

        #expect(model.session.isPlaying)
        #expect(try studio.moment().round?.ranges == model.session.round.ranges)
        #expect(try studio.moment().position == model.place)
    }

    @Test("[SR-85dd82/AK-z279] sounds none of the strokes", arguments: [0, 1])
    func leavesOutStrokes(click: Double) throws {
        let model: PracticeModel = try studio.open(song)
        try studio.apply(SoundSettings(band: SoundLevel(value: 1), click: SoundLevel(value: click)))
        // The engine takes the levels with its next samples.
        studio.advance()
        model.send(.togglePlayback)
        studio.run(for: 8, following: model)

        #expect(model.follow(at: studio.time).isSounding)
        #expect((studio.peak > 0) == (click > 0))
    }

    @Test("[SR-e7dd97/AK-nygc] plays the drums as loud as the drummer wants them", arguments: [0, 1])
    func playsDrums(loudness: Double) async throws {
        let folder: WorkFolder = try .init()
        let clicks: [Double] = [0.5, 1, 1.5, 2]
        let file: URL = try folder.write(WAVFile.bytes(clicks: clicks, duration: 4), to: "Drums.wav")
        let recordings: SongRecordings = .init(band: .silence, drums: try await .read(file))
        let model: PracticeModel = try studio.open(song, recordings: recordings)
        try studio.apply(SoundSettings(drums: SoundLevel(value: loudness), click: SoundLevel(value: 0)))
        studio.advance()
        model.send(.togglePlayback)
        studio.run(for: 4, following: model)

        #expect((studio.peak > 0) == (loudness > 0))
    }
}
