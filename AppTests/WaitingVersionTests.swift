import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks new files of a song that wait while the song in the library gets others.
@Suite("New version that waits")
struct WaitingVersionTests {
    /// How much later the strokes come in the new recording than in the music, in seconds.
    private static let delay: Double = 0.11
    /// The number of beats before the strokes in the new MIDI file.
    private static let emptyBeats: Int = 8

    /// The files that the drummer takes by hand.
    private let folder: WorkFolder
    /// The folder in iCloud Drive and the library.
    private let cloud: CloudRehearsal
    /// The song: 8 bars, whose recording starts with the MIDI file.
    private let song: LibrarySong.ID

    /// Prepares a library with one song from the folder.
    init() async throws {
        folder = try WorkFolder()
        cloud = try CloudRehearsal()
        try cloud.writeSong("Song")
        try await cloud.sync()
        song = try #require(cloud.songs.first?.id)
    }

    /// Writes a MIDI file of the same strokes behind two empty bars.
    private func newScore() throws -> URL {
        let rests: [Int] =
            Array(0..<Self.emptyBeats) + WorkFolder.rests.map { beat in beat + Self.emptyBeats }
        return try folder.write(
            MIDIFile.bytes(
                bars: 10, keys: [], rests: Set(rests), secondsPerBeat: MIDIFile.secondsPerBeat
            ),
            to: "New.mid"
        )
    }

    /// Writes another recording of the same strokes.
    private func newRecording() throws -> URL {
        try folder.writeSong("New", lateBy: Self.delay).appendingPathExtension("wav")
    }

    /// Takes a file for the song by hand; the song can get others before the file comes in.
    private func take(_ file: URL, after change: () async throws -> Void) async throws {
        let tray: ImportTray = folder.tray(for: cloud.shelf, replacing: song)
        await tray.add([file])
        try await change()
        while tray.isOutdated {
            await tray.update()
        }
        let draft: ImportDraft = try #require(tray.ready.first)
        _ = try cloud.shelf.add(draft, drumMap: tray.drumMap)
    }

    /// Tells whether the song has both new files, with the strokes where the new recording has them.
    private func hasStrokesInPlace() async throws -> Bool {
        let opened: PracticeCore.Song = try await cloud.shelf.open(song).song
        let first: PracticeCore.Position = try #require(opened.notes.first?.position)
        let beat: Double = opened.tempoMap.seconds(at: first) / MIDIFile.secondsPerBeat
        let second: Double = opened.tempoMap.seconds(at: first) + opened.placement.audioOffset
        return Int(beat.rounded()) == Self.emptyBeats && abs(second - Self.delay) < 0.005
    }

    @Test("[SR-887067/AK-bqwh] finds the strokes if the folder brings new notes in the meantime")
    func followsFolder() async throws {
        try await take(try newRecording()) {
            try cloud.put(try newScore(), as: "Song.mid")
            try await cloud.sync()
        }

        #expect(try await hasStrokesInPlace())
    }

    @Test("[SR-887067/AK-bqwh] finds the strokes if the folder brings a new recording in the meantime")
    func followsRecording() async throws {
        try await take(try newScore()) {
            try cloud.put(try newRecording(), as: "Song.wav")
            try await cloud.sync()
        }

        #expect(try await hasStrokesInPlace())
    }

    @Test("[SR-887067/AK-bqwh] finds the strokes if the drummer adds a file while one from the folder waits")
    func followsDrummer() async throws {
        let stage: TestStage = cloud.stage
        try cloud.put(try newRecording(), as: "Song.wav")
        // The drummer starts the song just when the app reads the new file.
        await cloud.keeper.take(try await cloud.look { stage.isPlaying = true })
        while !stage.isAwaited {
            try await Task.sleep(for: .milliseconds(1))
        }

        try await take(try newScore()) {
            // The file from the folder still waits.
        }
        stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(cloud.keeper.problem == nil)
        #expect(try await hasStrokesInPlace())
    }
}
