import CoreGraphics
import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks how a song gets its sound while its notes are on the screen already.
@Suite("Sound of a new song")
struct SoundLoaderTests {
    /// A song that gets its sound late.
    private let song: SlowSong

    /// Takes the song into a library.
    init() async throws { song = try await SlowSong() }

    @Test("[SR-6f5b71/AK-q63d] opens a song without its recording")
    func opensNotesFirst() async throws {
        try song.writeRecording([])
        let model: PracticeModel = try await song.open()
        model.send(.loopBars(2..<4))
        model.send(.stepTempo(-4))
        model.send(.togglePlayback)

        let place: PracticeCore.Position = model.session.song.practiceBars[2].range.lowerBound
        #expect(model.session.song.practiceBars.count == 8)
        #expect(model.follow(at: 0).scene.position == place.sixteenths)
        #expect(!model.follow(at: 1).isSounding)
        #expect(model.session.isPlaying)
        #expect(model.session.round.tempoRatio < 1)
        #expect(try song.shelf.record(of: song.id) == model.session.record)
    }

    @Test("[SR-4c4e64/AK-dskk] plays a song that the drummer started before its sound was ready")
    func keepsStart() async throws {
        let model: PracticeModel = try await song.open()
        try song.load(for: model)
        model.send(.togglePlayback)
        model.send(.loopBars(2..<4))
        try await song.studio.waitForRecordings()
        #expect(song.studio.expectCount > 0)
        model.send(.stepTempo(-10))
        model.send(.setGain(decibels: 4))

        try await song.studio.finish()

        let player: SilentPlayer = try #require(song.studio.players.last)
        #expect(player.startCount == 1)
        #expect(player.gain == 4)
        #expect(player.moment(at: song.studio.clock.time).round == model.session.round)
        #expect(model.session.round.start == model.session.song.practiceBars[2].range.lowerBound)
        #expect(model.session.round.tempoRatio < 1)
        #expect(model.follow(at: song.studio.clock.time).isSounding)

        // The round after it follows without a gap: two bars at 70 beats per minute last less than 7 seconds.
        song.studio.clock.time = 8
        #expect(model.follow(at: song.studio.clock.time).isSounding)
        #expect(player.startCount == 1)
    }

    @Test("[SR-4c4e64/AK-dskk] counts a waiting song in as the drummer wants it when the sound is ready")
    func countsIn() async throws {
        let model: PracticeModel = try await song.open()
        try song.load(for: model)
        model.send(.togglePlayback)
        try await song.studio.waitForRecordings()
        model.set(\.countInBars, to: 1)

        try await song.studio.finish()

        #expect(song.studio.players.last?.moment(at: 1).phase == .countIn(CountIn(beat: 3, beatCount: 4)))
    }

    @Test("[SR-4c4e64/AK-n7xq] stays silent if the drummer has stopped the song again")
    func keepsStop() async throws {
        let model: PracticeModel = try await song.open()
        try song.load(for: model)
        model.send(.togglePlayback)
        model.send(.togglePlayback)

        try await song.studio.finish()

        #expect(song.studio.players.map(\.startCount) == [0])
        #expect(song.studio.readyCount == 1)
        #expect(!model.follow(at: 1).isSounding)
        model.send(.togglePlayback)
        #expect(song.studio.players.map(\.startCount) == [1])
    }

    @Test("[SR-4c4e64/AK-gpsd] waits for a finger that moves a started song")
    func waitsForFinger() async throws {
        let model: PracticeModel = try await song.open()
        let place: PracticeCore.Position = model.session.song.practiceBars[5].range.lowerBound
        try song.load(for: model)
        model.send(.togglePlayback)
        model.handle(.scrub(place))

        try await song.studio.finish()
        #expect(song.studio.players.map(\.startCount) == [0])

        model.handle(.endScrub)
        #expect(song.studio.players.map(\.startCount) == [1])
        #expect(model.session.round.start == place)
    }

    @Test("[SR-4c4e64/AK-q7hw] tells after a while that the sound is loading")
    func tellsReason() async throws {
        let model: PracticeModel = try await song.open()
        try song.load(for: model)
        try await Task.sleep(for: .seconds(0.6))
        #expect(model.news == nil)

        let start: ContinuousClock.Instant = .now
        model.send(.togglePlayback)
        #expect(model.news == nil)
        while model.news == nil {
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(start.duration(to: .now) >= .milliseconds(500))
        #expect(model.news == SoundLoader.hint)

        try await song.studio.finish()
        #expect(model.news == nil)
        #expect(model.session.isPlaying)
    }

    @Test(
        "[SR-4c4e64/AK-q7hw] no longer tells that the sound is loading once it is ready",
        arguments: [.perform(.togglePlayback), .scrub(.zero)] as [StageGesture]
    )
    func takesReasonBack(gesture: StageGesture) async throws {
        let model: PracticeModel = try await song.open()
        try song.load(for: model)
        model.send(.togglePlayback)
        while model.news == nil {
            try await Task.sleep(for: .milliseconds(1))
        }
        model.handle(gesture)

        try await song.studio.finish()

        #expect(model.news == nil)
        #expect(song.studio.players.map(\.startCount) == [0])
    }

    @Test("[SR-6f5b71/AK-g68m] gets only the sound of the newest song ready")
    func followsNewestSong() async throws {
        let old: PracticeModel = try await song.open()
        let new: PracticeModel = try await song.open()
        try song.load(for: old)
        old.send(.togglePlayback)
        try await song.studio.waitForRecordings()
        song.studio.loader.load(.init(band: nil, drums: nil), for: new)

        try await song.studio.finish()

        #expect(song.studio.players.map(\.startCount) == [0])
        #expect(song.studio.readyCount == 1)
        #expect(song.studio.errors.isEmpty)
        new.send(.togglePlayback)
        #expect(song.studio.players.map(\.startCount) == [1])
    }

    @Test("[SR-6f5b71/AK-zr1v] ends a song with its recording and remembers that")
    func followsRecording() async throws {
        let model: PracticeModel = try await song.open()
        model.send(.togglePlayback)
        let picture: UUID = model.pictureVersion
        try song.writeRecording(WAVFile.bytes(clicks: [1], duration: 20))
        try song.load(for: model)

        try await song.studio.finish()

        #expect(model.session.song.practiceBars.count == 10)
        #expect(model.session.isPlaying)
        #expect(model.pictureVersion != picture)
        #expect(try await song.shelf.open(song.id).song.practiceBars.count == 10)
    }

    @Test(
        "[SR-6f5b71/AK-d0z1] leaves the notes to a finger until it has marked bars or let go",
        arguments: [.perform(.loopBars(2..<4)), .cancel] as [StageGesture]
    )
    func waitsWithPicture(end: StageGesture) async throws {
        let model: PracticeModel = try await song.open()
        let picture: UUID = model.pictureVersion
        model.handle(.preview(.loopBars(2..<4), finger: .zero))
        try song.writeRecording(WAVFile.bytes(clicks: [1], duration: 20))
        try song.load(for: model)

        try await song.studio.finish()
        #expect(model.session.song.practiceBars.count == 10)
        #expect(model.pictureVersion == picture)
        #expect(model.shown.loopBars == 2..<4)

        model.handle(end)
        #expect(model.pictureVersion != picture)
        #expect(model.session.loopBars == (end == .cancel ? 0..<10 : 2..<4))
    }

    @Test("[SR-6f5b71/AK-d0z1] leaves the notes to a finger that only rests or wants to tap")
    func waitsForRestingFinger() async throws {
        let model: PracticeModel = try await song.open()
        let picture: UUID = model.pictureVersion
        model.setTouched(.notes, true)
        model.setTouched(.songLine, true)
        try song.writeRecording(WAVFile.bytes(clicks: [1], duration: 20))
        try song.load(for: model)

        try await song.studio.finish()
        #expect(model.session.song.practiceBars.count == 10)
        #expect(model.pictureVersion == picture)

        // A second finger, a pedal or the other hand must not take the notes away from the finger.
        model.handle(.cancel)
        model.send(.setTempo(beatsPerMinute: 90))
        model.setTouched(.songLine, false)
        #expect(model.pictureVersion == picture)

        model.setTouched(.notes, false)
        #expect(model.pictureVersion != picture)
    }

    @Test("[SR-76200e/AK-s2mk] measures how loud a song is each time it opens")
    func measuresLoudness() async throws {
        // The gain belongs to recordings that the song no longer has.
        try await setSuggestedGain(9)
        let model: PracticeModel = try await song.open()
        try song.load(for: model)

        try await song.studio.finish()

        let gain: Double = try await song.shelf.recordings(of: song.id).suggestedGain()
        #expect(gain != 0)
        #expect(gain != 9)
        #expect(song.studio.players.last?.gain == gain)
        #expect(model.session.gainDecibels == gain)
        #expect(try song.shelf.record(of: song.id).suggestedGain == gain)
    }

    @Test("[SR-6ca7dd/AK-f1v1] keeps nothing of a song that opens again with new files")
    func leavesClosingSong() async throws {
        try await setSuggestedGain(9)
        let model: PracticeModel = try await song.open()
        model.isClosing = true
        try song.load(for: model)

        try await song.studio.finish()

        #expect(try song.shelf.record(of: song.id).suggestedGain == 9)
    }

    /// Stores another gain that the recordings call for.
    private func setSuggestedGain(_ gain: Double) async throws {
        let opened: SongShelf.OpenedSong = try await song.shelf.open(song.id)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        session.suggestGain(gain)
        try song.shelf.save(session, of: song.id)
    }
}
