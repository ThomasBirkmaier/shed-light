import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLoop

/// Checks what a drummer sees of the files of a song.
@Suite("Files of a song")
struct SongFileTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// The library with the song.
    private let shelf: SongShelf
    /// The song, which has a recording and notes.
    private let song: LibrarySong.ID

    /// The files of the song in the library.
    private var files: SongFiles { get throws { try shelf.files(of: song) } }

    /// Prepares a library with one song.
    init() async throws {
        folder = try WorkFolder()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Store")))
        let new: URL = try folder.writeSong("Song", lateBy: 0.11)
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([new.appendingPathExtension("mid"), new.appendingPathExtension("wav")])
        let draft: ImportDraft = try #require(tray.ready.first)
        song = try #require(try shelf.add(draft, drumMap: tray.drumMap))
    }

    /// Lets a file take the place of one of the song.
    private func replace(_ part: SongPart, with file: URL) async throws {
        let tray: ImportTray = folder.tray(for: shelf, replacing: song)
        await tray.add(file, as: part, for: nil)
        let draft: ImportDraft = try #require(tray.ready.first)
        #expect(try shelf.add(draft, drumMap: tray.drumMap) == song)
    }

    @Test("[SR-fec05e/AK-fxgm] knows the names of the files")
    func knowsNames() async throws {
        #expect(try files.originalNames == [.band: "Song.wav", .score: "Song.mid"])

        let score: URL = try folder.write(MIDIFile.bytes(bars: 2, keys: []), to: "Drums final.mid")
        try await replace(.score, with: score)

        #expect(try files.originalNames == [.band: "Song.wav", .score: "Drums final.mid"])
    }

    @Test("[SR-fec05e/AK-y051] tells what each file is for")
    func tellsUse() async throws {
        let before: SongFiles = try files
        #expect(SongPart.inOrder.map(before.use) == ["Song", "Drums", "Notes"])
        #expect(SongPart.inOrder.map(before.fileName) == ["Song.wav", nil, "Song.mid"])

        try await replace(.drums, with: folder.writeSong("Hits", lateBy: 0.11).appendingPathExtension("wav"))

        let after: SongFiles = try files
        #expect(SongPart.inOrder.map(after.use) == ["Song without drums", "Drums", "Notes"])
        #expect(SongPart.inOrder.map(after.fileName) == ["Song.wav", "Hits.wav", "Song.mid"])
    }

    @Test("[SR-fec05e/AK-y051] tells the format of a file from earlier times")
    func tellsFormat() throws {
        var old: SongFiles = try files
        old.originalNames = [:]

        #expect(SongPart.inOrder.map(old.fileName) == ["WAV file", nil, "MID file"])
    }

    @Test("[SR-fec05e/AK-mvqr] takes a file as the part that the drummer chose, whatever its name says")
    func takesChosenPart() async throws {
        let recording: Recording = try await shelf.open(song).recordings.band

        try await replace(
            .drums,
            with: folder.writeSong("Final wo Drums", lateBy: 0.23).appendingPathExtension("wav")
        )
        try await replace(
            .band,
            with: folder.writeSong("New Drums", lateBy: 0.23).appendingPathExtension("wav")
        )

        let again: SongRecordings = try await shelf.open(song).recordings
        #expect(again.band.left != recording.left)
        #expect(!again.drums.left.isEmpty)
        #expect(try files.originalNames[.drums] == "Final wo Drums.wav")
        #expect(try files.originalNames[.band] == "New Drums.wav")

        try shelf.removeDrumRecording(of: song)
        #expect(try files.originalNames == [.band: "New Drums.wav", .score: "Song.mid"])
    }
}
