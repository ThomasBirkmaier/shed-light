import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks what reaches the engine while no device asks it for sound, as before the first start of a song.
@Suite("Engine without a device")
struct RestingEngineTests {
    /// The number of changes in a row, more than the engine keeps for later.
    private static let changeCount: Int = 600

    /// The song that comes with the app.
    private let song: Song = .init(
        file: DemoSong.score,
        placement: .unmeasured,
        audioDuration: nil,
        edits: .unchanged
    )
    /// Makes the sound.
    private let studio: SilentStudio

    /// Prepares the engine.
    init() throws { studio = try SilentStudio(delay: 0) }

    @Test(
        "[SR-c557c6/AK-t1qj] takes every shift of the notes",
        arguments: [StrokeShift.bars(1), .beats(1), .milliseconds(5)]
    )
    func takesShifts(shift: StrokeShift) throws {
        let model: PracticeModel = try studio.open(song)
        for _: Int in 0..<Self.changeCount {
            model.send(.moveStrokes(shift))
        }

        #expect(studio.errors.isEmpty)
    }

    @Test("[SR-c557c6/AK-t1qj] plays the recording where many shifts in a row have put it")
    func playsShiftedRecording() async throws {
        let folder: WorkFolder = try .init()
        let file: URL = try folder.write(WAVFile.bytes(clicks: [4], duration: 8), to: "Band.wav")
        let recordings: SongRecordings = .init(band: try await .read(file), drums: .silence)
        let model: PracticeModel = try studio.open(song, recordings: recordings)
        try studio.apply(SoundSettings(click: SoundLevel(value: 0)))
        for _: Int in 0..<Self.changeCount {
            model.send(.moveStrokes(.milliseconds(5)))
        }
        model.send(.togglePlayback)
        for _: Int in 0..<800 where studio.peak == 0 {
            studio.run(for: 0.01, following: model)
        }

        #expect(studio.peak > 0)
        #expect(abs(song.tempoMap.seconds(at: try studio.moment().position) - 1) < 0.03)
    }

    @Test("takes every change of what the click announces")
    func takesAnnouncements() throws {
        let model: PracticeModel = try studio.open(song)
        for index: Int in 0..<Self.changeCount {
            model.set(\.announcement, to: index.isMultiple(of: 2) ? .silent : .asWritten)
        }

        #expect(studio.errors.isEmpty)
    }
}
