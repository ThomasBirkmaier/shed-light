import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks what happens to a song whose recording the app cannot read.
@Suite("Song without its sound")
struct SoundFailureTests {
    /// A song that gets its sound late.
    private let song: SlowSong

    /// Takes the song into a library.
    init() async throws { song = try await SlowSong() }

    @Test("[SR-4c4e64/AK-h9zs] stops a song without a sound and tries again with the next start")
    func triesAgain() async throws {
        let model: PracticeModel = try await song.open()
        let files: SongFiles = try song.shelf.files(of: song.id)
        let place: URL = try #require(files.audio)
        let recording: [UInt8] = .init(try Data(contentsOf: place))
        try song.writeRecording([])
        song.studio.loader.load(files.recordingFiles, for: model)
        model.send(.togglePlayback)

        try await song.studio.finish()
        #expect(song.studio.errors.count == 1)
        #expect(song.studio.players.isEmpty)
        #expect(!model.session.isPlaying)
        #expect(model.news == nil)

        try song.writeRecording(recording)
        model.send(.togglePlayback)
        try await song.studio.finish()
        #expect(song.studio.errors.count == 1)
        #expect(song.studio.players.map(\.startCount) == [1])
        #expect(model.session.isPlaying)
    }

    @Test("[SR-4c4e64/AK-h9zs] reads a recording only once if it fails under a finger", arguments: [2, 8])
    func failsUnderFinger(bar: Int) async throws {
        let model: PracticeModel = try await song.open()
        // A finger moves the song at most to the last moment before the end of its last bar.
        let end: PracticeCore.Position = model.session.song.practiceBars[bar - 1].range.upperBound
        let place: PracticeCore.Position = .init(ticks: end.ticks - 1)
        try song.writeRecording([])
        try song.load(for: model)
        model.send(.togglePlayback)
        model.handle(.scrub(place))

        try await song.studio.finish()

        #expect(song.studio.errors.count == 1)
        #expect(!model.session.isPlaying)
        #expect(model.session.position == place)
    }

    @Test("[SR-6f5b71/AK-g68m] tells nothing about a song that gave way to another one before it was read")
    func forgetsUnreadableSong() async throws {
        let models: [PracticeModel] = [try await song.open(), try await song.open(), try await song.open()]
        song.studio.loader.load(.init(band: nil, drums: nil), for: models[0])
        try await song.studio.waitForRecordings()
        // Without its recording, the second song fails as soon as the first one makes room.
        try song.writeRecording([])
        try song.load(for: models[1])
        song.studio.loader.load(.init(band: nil, drums: nil), for: models[2])
        models[2].send(.togglePlayback)

        try await song.studio.finish()

        #expect(song.studio.errors.isEmpty)
        #expect(song.studio.readyCount == 1)
        #expect(models.map(\.hasSound) == [false, false, true])
        #expect(models[2].session.isPlaying)
    }
}
