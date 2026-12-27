import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// A song of the library that gets its sound only when the test says so.
///
/// It has 8 bars at 120 beats per minute and a recording that is as long.
struct SlowSong {
    /// The songs of the drummer.
    let shelf: SongShelf
    /// The identity of the song.
    let id: LibrarySong.ID
    /// Makes the players.
    let studio: SlowStudio = .init()
    /// The files of the test.
    private let folder: WorkFolder

    /// Takes the song into a library.
    init() async throws {
        folder = try WorkFolder()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Store")))
        let files: URL = try folder.writeSong("Song", lateBy: 0)
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([files.appendingPathExtension("mid"), files.appendingPathExtension("wav")])
        let draft: ImportDraft = try #require(tray.ready.first)
        let added: LibrarySong.ID? = try shelf.add(draft, drumMap: tray.drumMap)
        id = try #require(added)
    }

    /// Opens the song without its sound, as the screen shows it.
    func open() async throws -> PracticeModel {
        let opened: SongShelf.OpenedSong = try await shelf.open(id)
        return PracticeModel(
            title: "Song",
            session: PracticeSession(song: opened.song, record: opened.record, settings: .standard),
            player: nil
        ) { [shelf, id] session in
            do {
                try shelf.save(session, of: id)
            } catch {
                Issue.record(error)
            }
        }
    }

    /// Starts to get the sound of the opened song ready.
    func load(for model: PracticeModel) throws {
        studio.loader.load(try shelf.files(of: id).recordingFiles, for: model)
    }

    /// Changes the recording of the song behind the back of the app.
    func writeRecording(_ bytes: [UInt8]) throws {
        try folder.write(bytes, to: "Store/songs/\(id.uuidString)/band.wav")
    }
}
