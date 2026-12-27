import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLoop

/// Checks how a song gets its sound while its notes are on the screen already.
@Suite("Sound of a new song")
struct SoundLoaderTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// The songs of the drummer.
    private let shelf: SongShelf
    /// A song of 8 bars at 120 beats per minute with a recording that is as long.
    private let song: LibrarySong.ID
    /// Makes the players.
    private let studio: SlowStudio = .init()

    /// Takes the song into a library.
    init() async throws {
        folder = try WorkFolder()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Store")))
        let files: URL = try folder.writeSong("Song", lateBy: 0)
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([files.appendingPathExtension("mid"), files.appendingPathExtension("wav")])
        let draft: ImportDraft = try #require(tray.ready.first)
        let added: LibrarySong.ID? = try shelf.add(draft, drumMap: tray.drumMap)
        song = try #require(added)
    }

    /// Opens the song without its sound, as the screen shows it.
    private func open() async throws -> PracticeModel {
        let opened: SongShelf.OpenedSong = try await shelf.open(song)
        return PracticeModel(
            title: "Song",
            session: PracticeSession(song: opened.song, record: opened.record, settings: .standard),
            player: nil
        ) { [shelf, song] session in
            do {
                try shelf.save(session, of: song)
            } catch {
                Issue.record(error)
            }
        }
    }

    /// Changes the recording of the song behind the back of the app.
    private func writeRecording(_ bytes: [UInt8]) throws {
        try folder.write(bytes, to: "Store/songs/\(song.uuidString)/band.wav")
    }

    @Test("[SR-6f5b71/AK-q63d] opens a song without its recording")
    func opensNotesFirst() async throws {
        try writeRecording([])
        let model: PracticeModel = try await open()
        model.send(.loopBars(2..<4))
        model.send(.togglePlayback)

        let place: PracticeCore.Position = model.session.song.practiceBars[2].range.lowerBound
        #expect(model.session.song.practiceBars.count == 8)
        #expect(model.follow(at: 0).scene.position == place.sixteenths)
        #expect(!model.follow(at: 1).isSounding)
        #expect(model.session.isPlaying)
        #expect(try shelf.record(of: song) == model.session.record)
    }

    @Test("[SR-4c4e64/AK-dskk] plays a song that the drummer started before its sound was ready")
    func keepsStart() async throws {
        let model: PracticeModel = try await open()
        studio.loader.load(try shelf.files(of: song), for: model)
        model.send(.togglePlayback)
        model.send(.loopBars(2..<4))
        try await studio.waitForRecordings()
        #expect(studio.expectCount > 0)
        model.send(.stepTempo(-10))
        model.send(.setGain(decibels: 4))

        try await studio.finish()

        let player: SilentPlayer = try #require(studio.players.last)
        #expect(player.startCount == 1)
        #expect(player.gain == 4)
        #expect(player.moment(at: studio.clock.time).round == model.session.round)
        #expect(model.session.round.start == model.session.song.practiceBars[2].range.lowerBound)
        #expect(model.session.round.tempoRatio < 1)
        #expect(model.follow(at: studio.clock.time).isSounding)

        // The round after it follows without a gap.
        studio.clock.time = 6
        #expect(model.follow(at: studio.clock.time).isSounding)
        #expect(player.startCount == 1)
    }

    @Test("[SR-4c4e64/AK-n7xq] stays silent if the drummer has stopped the song again")
    func keepsStop() async throws {
        let model: PracticeModel = try await open()
        studio.loader.load(try shelf.files(of: song), for: model)
        model.send(.togglePlayback)
        model.send(.togglePlayback)

        try await studio.finish()

        #expect(studio.players.map(\.startCount) == [0])
        #expect(studio.readyCount == 1)
        #expect(!model.follow(at: 1).isSounding)
        model.send(.togglePlayback)
        #expect(studio.players.map(\.startCount) == [1])
    }

    @Test("[SR-4c4e64/AK-gpsd] waits for a finger that moves a started song")
    func waitsForFinger() async throws {
        let model: PracticeModel = try await open()
        let place: PracticeCore.Position = model.session.song.practiceBars[5].range.lowerBound
        studio.loader.load(try shelf.files(of: song), for: model)
        model.send(.togglePlayback)
        model.handle(.scrub(place))

        try await studio.finish()
        #expect(studio.players.map(\.startCount) == [0])

        model.handle(.endScrub)
        #expect(studio.players.map(\.startCount) == [1])
        #expect(model.session.round.start == place)
    }

    @Test("[SR-4c4e64/AK-q7hw] tells after a while that the sound is loading")
    func tellsReason() async throws {
        let model: PracticeModel = try await open()
        studio.loader.load(try shelf.files(of: song), for: model)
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

        try await studio.finish()
        #expect(model.news == nil)
        #expect(model.session.isPlaying)
    }

    @Test("[SR-4c4e64/AK-h9zs] stops a song without a sound and tries again with the next start")
    func triesAgain() async throws {
        let model: PracticeModel = try await open()
        let files: SongFiles = try shelf.files(of: song)
        let place: URL = try #require(files.audio)
        let recording: [UInt8] = .init(try Data(contentsOf: place))
        try writeRecording([])
        studio.loader.load(files, for: model)
        model.send(.togglePlayback)

        try await studio.finish()
        #expect(studio.errors.count == 1)
        #expect(studio.players.isEmpty)
        #expect(!model.session.isPlaying)

        try writeRecording(recording)
        model.send(.togglePlayback)
        try await studio.finish()
        #expect(studio.errors.count == 1)
        #expect(studio.players.map(\.startCount) == [1])
        #expect(model.session.isPlaying)
    }

    @Test("[SR-6f5b71/AK-g68m] gets only the sound of the newest song ready")
    func followsNewestSong() async throws {
        let old: PracticeModel = try await open()
        let new: PracticeModel = try await open()
        studio.loader.load(try shelf.files(of: song), for: old)
        old.send(.togglePlayback)
        try await studio.waitForRecordings()
        studio.loader.load(nil, for: new)

        try await studio.finish()

        #expect(studio.players.map(\.startCount) == [0])
        #expect(studio.readyCount == 1)
        #expect(studio.errors.isEmpty)
        new.send(.togglePlayback)
        #expect(studio.players.map(\.startCount) == [1])
    }

    @Test("[SR-6f5b71/AK-zr1v] ends a song with its recording and remembers that")
    func followsRecording() async throws {
        let model: PracticeModel = try await open()
        model.send(.togglePlayback)
        let picture: UUID = model.pictureVersion
        try writeRecording(WAVFile.bytes(clicks: [1], duration: 20))
        studio.loader.load(try shelf.files(of: song), for: model)

        try await studio.finish()

        #expect(model.session.song.practiceBars.count == 10)
        #expect(model.session.isPlaying)
        #expect(model.pictureVersion != picture)
        #expect(try await shelf.open(song).song.practiceBars.count == 10)
    }

    @Test("[SR-76200e/AK-s2mk] measures how loud a song is each time it opens")
    func measuresLoudness() async throws {
        // The gain belongs to recordings that the song no longer has.
        try await setSuggestedGain(9)
        let model: PracticeModel = try await open()
        studio.loader.load(try shelf.files(of: song), for: model)

        try await studio.finish()

        let gain: Double = try await shelf.recordings(of: song).suggestedGain()
        #expect(gain != 0)
        #expect(gain != 9)
        #expect(studio.players.last?.gain == gain)
        #expect(model.session.gainDecibels == gain)
        #expect(try shelf.record(of: song).suggestedGain == gain)
    }

    @Test("[SR-6ca7dd/AK-f1v1] keeps nothing of a song that opens again with new files")
    func leavesClosingSong() async throws {
        try await setSuggestedGain(9)
        let model: PracticeModel = try await open()
        model.isClosing = true
        studio.loader.load(try shelf.files(of: song), for: model)

        try await studio.finish()

        #expect(try shelf.record(of: song).suggestedGain == 9)
    }

    /// Stores another gain that the recordings call for.
    private func setSuggestedGain(_ gain: Double) async throws {
        let opened: SongShelf.OpenedSong = try await shelf.open(song)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        session.suggestGain(gain)
        try shelf.save(session, of: song)
    }
}
