import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks how the app takes files for a song that has got others while they waited.
@Suite("App with files that wait")
struct AppModelWaitingTests {
    /// The files of the test.
    private let folder: WorkFolder

    /// Prepares an app without any data.
    init() throws {
        folder = try WorkFolder()
    }

    @Test("[SR-887067/AK-bqwh] takes a new recording for the notes that came in while it waited")
    func takesRecordingForNewNotes() async throws {
        let delay: Double = 0.11
        let app: AppModel = .init(store: FileStore(folder: folder.url.appending(path: "Store")))
        await app.start()
        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "Song.mid")])
        await app.takeSongs()
        let shelf: SongShelf = try #require(app.shelf)
        let song: LibrarySong.ID = try #require(app.settings.openSong)
        let files: URL = try folder.writeSong("New", lateBy: delay)
        app.isLibraryOpen = true
        let tray: ImportTray = folder.tray(for: shelf, replacing: song)
        app.tray = tray
        app.libraryPages = [.newFiles(ObjectIdentifier(tray))]
        await tray.add([files.appendingPathExtension("wav")])

        let other: ImportTray = folder.tray(for: shelf, replacing: song)
        await other.add([files.appendingPathExtension("mid")])
        let draft: ImportDraft = try #require(other.ready.first)
        _ = try shelf.add(draft, drumMap: other.drumMap)
        #expect(tray.isOutdated)
        await app.takeSongs()

        #expect(app.tray == nil)
        #expect(!app.isLibraryOpen)
        let placement: SongPlacement? = app.practice?.session.song.placement
        #expect(placement?.source == .measured)
        #expect(abs((placement?.audioOffset ?? 0) - delay) < 0.005)
    }
}
