import AudioEngine
import Foundation
import Observation
import PracticeCore

/// The state of the whole app: its settings, its sound and the song on the screen.
@Observable
final class AppModel {
    /// The song on the screen, or nothing until it is ready.
    private(set) var practice: PracticeModel?
    /// The songs of the drummer, or nothing if the app cannot read them.
    private(set) var shelf: SongShelf?
    /// The songs that wait to come into the library, or nothing if none do.
    var tray: ImportTray?
    /// Tells whether the list of the songs covers the practice screen.
    var isLibraryOpen: Bool = false
    /// The song that the app is opening, or nothing if it is ready.
    private(set) var openingSong: LibrarySong.ID?
    /// What went wrong and still has to be shown.
    var problem: Problem?
    /// The settings that hold for the whole app.
    var settings: AppSettings = .standard {
        didSet {
            if settings != oldValue {
                settingsChanged(from: oldValue)
            }
        }
    }

    /// The measurement of how late the sound arrives, while its menu is open.
    @ObservationIgnored weak var sync: SyncModel?

    /// Everything that makes sound, or nothing until it is ready.
    private(set) var studio: Studio?

    /// The wireless device that the drummer listens with, if the app does not know yet how late it plays.
    var unmatchedDevice: OutputDevice? {
        studio?.device.flatMap { device in settings.isUnmatched(device) ? device : nil }
    }

    /// The folder for the copies of files on their way into the library.
    @ObservationIgnored private let importFolder: URL = .temporaryDirectory.appending(
        path: "Import",
        directoryHint: .isDirectory
    )
    /// Opens one song after the other, because the sound has room for one song.
    @ObservationIgnored private let openings: JobQueue = .init()
    /// The number of songs that the drummer asked for so far; only the newest one counts.
    @ObservationIgnored private var requestCount: Int = 0
    /// Files that came from another app before this one was ready.
    @ObservationIgnored private var waitingFiles: [URL] = []
    /// Keeps what the drummer changes.
    @ObservationIgnored private let store: any AppStore & SongStore

    /// Creates the state of an app that keeps its data in a store.
    init(store: any AppStore & SongStore) {
        self.store = store
    }

    /// Prepares the sound and opens the first song.
    func start() async {
        guard studio == nil else {
            return
        }
        // A tray deletes its files itself, unless the app ended while it was open.
        try? FileManager.default.removeItem(at: importFolder)
        do {
            settings = try store.settings() ?? .standard
        } catch {
            problem = Problem(title: "The settings could not be read", error: error)
        }
        do {
            let new: Studio = try .init(engine: try await Studio.makeEngine(), settings: settings.sound)
            new.report = { [weak self] error in
                self?.practice?.stop()
                self?.problem = Problem(title: "The sound stopped", error: error)
            }
            new.songStarts = { [weak self] in self?.sync?.stop() }
            studio = new
            deviceChanged()
        } catch {
            problem = Problem(title: "The app cannot play sound", error: error)
        }
        do {
            shelf = try SongShelf(store: store)
        } catch {
            problem = Problem(title: "The library could not be read", error: error)
        }
        if let song: LibrarySong.ID = settings.openSong {
            await open(song)
        }
        if practice == nil {
            await openDemo()
        }
        if !waitingFiles.isEmpty {
            await receive(waitingFiles)
        }
    }

    /// Opens the song that comes with the app.
    func openDemo() async {
        if await loadDemo() {
            closeLibrary()
        }
    }

    /// Puts the song that comes with the app on the screen and tells whether that worked.
    @discardableResult
    private func loadDemo() async -> Bool {
        await attempt { [self] in
            let record: SongRecord = try store.demoRecord() ?? .new
            let song: PracticeCore.Song = .init(
                score: DemoSong.score,
                audioDuration: nil,
                edits: record.edits
            )
            try await show(
                PracticeSession(song: song, record: record, settings: settings.practice),
                title: DemoSong.title,
                recording: .silence
            ) { [store] session in
                try store.save(demoRecord: session.record)
            }
            settings.openSong = nil
        }
    }

    /// Opens a song of the library.
    func open(_ id: LibrarySong.ID) async {
        if await load(id) {
            closeLibrary()
        }
    }

    /// Shows the practice screen, unless new songs came in while the app was opening one.
    private func closeLibrary() {
        if tray == nil {
            isLibraryOpen = false
        }
    }

    /// Reads the open song again after its drum map changed.
    func reopen() async {
        if let song: LibrarySong.ID = openingSong ?? settings.openSong {
            await load(song)
        }
    }

    /// Puts a song of the library on the screen and tells whether that worked.
    @discardableResult
    private func load(_ id: LibrarySong.ID) async -> Bool {
        guard let shelf: SongShelf, let entry: LibrarySong = shelf.library.song(id) else {
            return false
        }
        openingSong = id
        defer {
            if openingSong == id {
                openingSong = nil
            }
        }
        return await attempt { [self] in
            let opened: SongShelf.OpenedSong = try await shelf.open(id)
            try await show(
                PracticeSession(song: opened.song, record: opened.record, settings: settings.practice),
                title: entry.title,
                recording: opened.recording
            ) { [shelf] session in
                try shelf.save(session, of: id)
            }
            settings.openSong = id
        }
    }

    /// Takes files that come from another app.
    func receive(_ files: [URL]) async {
        guard let openTray: ImportTray = openTray() else {
            waitingFiles += files
            return
        }
        isLibraryOpen = true
        await openTray.add(files)
    }

    /// Returns the tray for new songs and opens it if there is none.
    @discardableResult
    func openTray() -> ImportTray? {
        guard let shelf: SongShelf else {
            return nil
        }
        if tray == nil {
            tray = ImportTray(
                for: shelf,
                folder: importFolder.appending(path: UUID().uuidString, directoryHint: .isDirectory)
            ) { [weak self] in await self?.reopen() }
        }
        return tray
    }

    /// Takes all songs that are ready out of the tray into the library and opens the first one.
    func takeSongs() async {
        guard let shelf: SongShelf, let tray: ImportTray else {
            return
        }
        do {
            var new: [LibrarySong.ID] = []
            for draft: ImportDraft in tray.ready {
                new += [try shelf.add(draft, drumMap: tray.drumMap)].compactMap(\.self)
                tray.drop(draft)
            }
            self.tray = nil
            if let first: LibrarySong.ID = new.first {
                await open(first)
            }
        } catch {
            problem = Problem(title: "The song could not be saved", error: error)
        }
    }

    /// Gives an album another name, or tells why that did not work.
    func renameAlbum(_ album: Album.ID, to name: String) {
        do {
            try shelf?.rename(album, to: name)
        } catch {
            problem = Problem(title: "The album keeps its name", error: error)
        }
    }

    /// Changes titles, albums and playlists, or tells why that did not work.
    func changeLibrary(_ change: (inout Library) -> Void) {
        do {
            try shelf?.change(change)
        } catch {
            problem = Problem(title: "The library could not be saved", error: error)
        }
    }

    /// Deletes a song; if it is open, the song that comes with the app takes its place.
    func remove(_ id: LibrarySong.ID) async {
        if id == openingSong || id == settings.openSong {
            await loadDemo()
        }
        do {
            try shelf?.remove(id)
        } catch {
            problem = Problem(title: "The song could not be deleted", error: error)
        }
    }

    /// Opens a song after those before, unless the drummer asks for another one in the meantime.
    ///
    /// - Parameter open: Opens the song.
    /// - Returns: Whether the song is open; if that did not work, the drummer reads the reason.
    private func attempt(_ open: @escaping () async throws -> Void) async -> Bool {
        requestCount += 1
        let request: Int = requestCount
        var isOpen: Bool = false
        await openings.run { [self] in
            guard request == requestCount else {
                return
            }
            do {
                try await open()
                isOpen = request == requestCount
            } catch {
                problem = Problem(title: "The song could not be opened", error: error)
            }
        }
        return isOpen
    }

    /// Puts a song on the screen.
    private func show(
        _ session: PracticeSession,
        title: String,
        recording: Recording,
        save: @escaping (PracticeSession) throws -> Void
    ) async throws {
        guard let studio: Studio else {
            throw SoundError.noOutput
        }
        practice?.stop()
        let player: EnginePlayer = try await studio.open(session, recording: recording)
        // The song before can have started again while the new one got ready.
        practice?.stop()
        practice = PracticeModel(title: title, session: session, player: player) { [weak self] session in
            self?.settings.practice = session.settings
            do {
                try save(session)
            } catch {
                self?.problem = Problem(title: "Your progress could not be saved", error: error)
            }
        }
        practice?.style = settings.style
        practice?.barsPerRow = settings.barsPerRow
    }

    /// Keeps changed settings and hands them to those who need them.
    private func settingsChanged(from old: AppSettings) {
        if settings.sound != old.sound {
            studio?.apply(settings.sound)
        }
        practice?.style = settings.style
        practice?.barsPerRow = settings.barsPerRow
        do {
            try store.save(settings: settings)
        } catch {
            problem = Problem(title: "The settings could not be saved", error: error)
        }
    }
}
