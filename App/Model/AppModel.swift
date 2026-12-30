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
    /// The covers of the songs.
    let covers: CoverRack = .init()
    /// Keeps the library like the folder in iCloud Drive, or nothing if the app cannot do that.
    private(set) var keeper: FolderKeeper?
    /// The songs that wait to come into the library, or nothing if none do.
    var tray: ImportTray?
    /// Tells whether the library is on the screen, and not the notes.
    var isLibraryOpen: Bool = false {
        didSet {
            slide.follow(library: isLibraryOpen, isAhead: comesFromNotes)
            studio?.apply(heardSound)
        }
    }
    /// Moves the notes aside, so that the library comes out below them.
    let slide: NotesSlide = .init()
    /// The pages that lie over the first one of the library.
    var libraryPages: [LibraryPage] = [] {
        didSet {
            if tray != nil, !libraryPages.contains(where: \.isNewFiles) {
                // The drummer went back.
                tray = nil
            }
            if comesFromNotes, libraryPages.isEmpty {
                comesFromNotes = false
                closeLibrary()
            }
        }
    }
    /// The song that the app is opening, or nothing if it is ready.
    private(set) var openingSong: LibrarySong.ID?
    /// How often the app has begun to open a song.
    private var openingCount: Int = 0
    /// The open song, for views that must not follow each change of the other settings.
    private(set) var openSong: LibrarySong.ID?
    /// The newest choice of a picture for each album and song, as long as the app reads the picture.
    var pictureChoices: [CoverOwner: UUID] = [:]
    /// What went wrong and still has to be shown.
    var problem: Problem?
    /// The settings that hold for the whole app.
    var settings: AppSettings = .standard {
        didSet {
            if settings.openSong != oldValue.openSong {
                openSong = settings.openSong
            }
            if settings != oldValue {
                settingsChanged(from: oldValue)
            }
        }
    }

    /// Tells whether the library shows how the notes of the open song lie against its recording.
    var isMatching: Bool = false {
        didSet { studio?.apply(heardSound) }
    }

    /// Tells whether the page of the library leads back to the notes.
    @ObservationIgnored var comesFromNotes: Bool = false

    /// The sound that the drummer hears: also what is mute, as long as the notes and the recording must be compared.
    private var heardSound: SoundSettings { isComparing ? settings.sound.audible : settings.sound }

    /// The measurement of how late the sound arrives, while its menu is open.
    @ObservationIgnored weak var sync: SyncModel?

    /// Everything that makes sound, or nothing until it is ready.
    private(set) var studio: Studio?
    /// Gets the sound of the open song ready, or nothing until the app can make any.
    @ObservationIgnored private var loader: SoundLoader?

    /// The folder for the copies of files on their way into the library.
    @ObservationIgnored private let importFolder: URL = .temporaryDirectory.appending(
        path: "Import",
        directoryHint: .isDirectory
    )
    /// Opens and starts the next song of a list, or nothing if none is about to start.
    private var goingOn: Task<Void, Never>?
    /// Opens one song after the other, because the screen has room for one song.
    @ObservationIgnored private let openings: JobQueue = .init()
    /// The number of songs that the drummer asked for so far; only the newest one counts.
    @ObservationIgnored private var requestCount: Int = 0
    /// Files that came from another app before this one was ready.
    @ObservationIgnored private var waitingFiles: [URL] = []
    /// Why the app cannot read the library, or nothing if it can or has not tried yet.
    @ObservationIgnored private(set) var libraryProblem: Problem?
    /// Keeps what the drummer changes.
    @ObservationIgnored private let store: any AppStore & FolderStore & SongStore

    /// Tells whether the next song of a list is about to start.
    var isGoingOn: Bool { goingOn != nil }

    /// Creates the state of an app that keeps its data in a store.
    init(store: any AppStore & FolderStore & SongStore) {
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
                self?.silence()
                self?.problem = Problem(title: "The sound stopped", error: error)
            }
            new.songStarts = { [weak self] in self?.sync?.stop() }
            studio = new
            loader = makeLoader(for: new)
            deviceChanged(to: Studio.currentDevice)
        } catch {
            problem = Problem(title: "The app cannot play sound", error: error)
        }
        do {
            shelf = try SongShelf(store: store)
        } catch {
            libraryProblem = Problem(title: "The library could not be read", error: error)
            reportMissingLibrary()
        }
        keeper = makeKeeper(store: store)
        await openFirstSong()
        if !waitingFiles.isEmpty {
            await receive(waitingFiles)
        }
    }

    /// Puts the song that comes with the app on the screen and tells whether that worked.
    @discardableResult
    func loadDemo() async -> Bool {
        await attempt { [self] _ in
            let record: SongRecord = try store.demoRecord() ?? .new
            let song: PracticeCore.Song = .init(
                file: DemoSong.score, placement: record.placement, audioDuration: nil, edits: record.edits
            )
            try show(
                PracticeSession(song: song, record: record, settings: settings.practice),
                title: DemoSong.title,
                files: DemoSong.recordings
            ) { [store] session in
                try store.save(demoRecord: session.record)
            }
            settings.open(nil)
            return true
        }
    }

    /// Puts a song of the library on the screen.
    ///
    /// - Parameters:
    ///   - id: The song.
    ///   - isWanted: Tells, as soon as the files are read, whether the song may still take the place of the open one.
    /// - Returns: Whether the song is open.
    @discardableResult
    func load(_ id: LibrarySong.ID, if isWanted: @escaping () -> Bool) async -> Bool {
        guard let shelf: SongShelf, let entry: LibrarySong = shelf.library.song(id) else {
            return false
        }
        openingSong = id
        openingCount += 1
        let number: Int = openingCount
        defer {
            // A second tap on the same song opens it again, and then only the end of that one counts.
            if openingCount == number {
                openingSong = nil
            }
        }
        return await attempt { [self] isNewest in
            if id == settings.openSong, let practice: PracticeModel {
                // The song goes on from here, so the shelf must know the place before it reads the song again.
                practice.stop()
                loader?.cancel()
                try shelf.carryOver(practice.session, of: id)
            }
            let opened: SongShelf.OpenedSong = try await shelf.open(id)
            guard isNewest(), isWanted() else {
                shelf.leave(opened, of: id)
                return false
            }
            try show(
                PracticeSession(song: opened.song, record: opened.record, settings: settings.practice),
                title: entry.title,
                files: opened.files.recordingFiles
            ) { [shelf] session in
                try shelf.save(session, of: id)
            }
            settings.open(id)
            return true
        }
    }

    /// Takes files that come from another app.
    func receive(_ files: [URL]) async {
        // Files that come while a song waits for a new version belong to this song.
        guard let openTray: ImportTray = tray ?? openTray(replacing: nil) else {
            waitingFiles += files
            return
        }
        isLibraryOpen = true
        await openTray.add(files)
    }

    /// Returns the tray for new songs, or for a new version of one song, and opens it with its page if there is none.
    ///
    /// The page for new songs lies over the first page of the library, that for a new version over that of its song.
    @discardableResult
    func openTray(replacing song: LibrarySong.ID?) -> ImportTray? {
        guard let shelf: SongShelf else {
            reportMissingLibrary()
            return nil
        }
        if let tray: ImportTray, tray.replacedSong?.id == song {
            return tray
        }
        let new: ImportTray = .init(
            for: shelf,
            replacing: song,
            folder: importFolder.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        ) { [weak self] in await self?.reopen() }
        tray = new
        comesFromNotes = comesFromNotes && song != nil
        let below: [LibraryPage] = song == nil ? [] : libraryPages.filter { page in !page.isNewFiles }
        libraryPages = below + [.newFiles(ObjectIdentifier(new))]
        return new
    }

    /// Opens a song after those before, unless the drummer asks for another one in the meantime.
    ///
    /// - Parameter open: Opens the song unless it learns that it is no longer the newest one, and tells whether it did.
    /// - Returns: Whether the song is open; if that did not work, the drummer reads the reason.
    private func attempt(_ open: @escaping (_ isNewest: () -> Bool) async throws -> Bool) async -> Bool {
        requestCount += 1
        let request: Int = requestCount
        let isNewest: () -> Bool = { [self] in request == requestCount }
        var isOpen: Bool = false
        await openings.run { [self] in
            guard isNewest() else {
                return
            }
            do {
                isOpen = try await open(isNewest) && isNewest()
            } catch {
                problem = Problem(title: "The song could not be opened", error: error)
            }
        }
        return isOpen
    }

    /// Puts a song on the screen at once and gets its sound ready afterwards.
    ///
    /// - Parameters:
    ///   - session: The state of practicing the song.
    ///   - title: The title of the song.
    ///   - files: The recordings of the song.
    ///   - save: Keeps the changes of the drummer.
    /// - Throws: `SoundError.noOutput` if the app cannot play any sound.
    private func show(
        _ session: PracticeSession,
        title: String,
        files: RecordingFiles,
        save: @escaping (PracticeSession) throws -> Void
    ) throws {
        guard let studio: Studio, let loader: SoundLoader else {
            throw SoundError.noOutput
        }
        practice?.stop()
        let isIslandLeft: Bool = practice?.island.isLeft ?? false
        let new: PracticeModel = .init(title: title, session: session, player: nil) { [weak self] session in
            self?.settings.practice = session.settings
            do {
                try save(session)
            } catch {
                self?.problem = Problem(title: "Your changes could not be saved", error: error)
            }
        }
        new.island.isLeft = isIslandLeft
        new.style = settings.style
        new.zoom = settings.openingZoom
        new.zoomChanged = { [weak self] zoom in self?.settings.zoom = zoom }
        new.songEnded = { [weak self] in self?.goOn() }
        practice = new
        studio.hasDrums = files.drums != nil
        loader.load(files, for: new)
    }

    /// Lets the next song of a list follow the one that is over, unless the drummer has chosen another one already or
    /// still compares the notes of this one with its recording.
    private func goOn() {
        guard !openings.isBusy, !isComparing else {
            return
        }
        goingOn = Task {
            await playNext()
            if !Task.isCancelled {
                goingOn = nil
            }
        }
    }

    /// Lets no other song start by itself, because something else needs or took the sound.
    func stay() {
        goingOn?.cancel()
        goingOn = nil
    }

    /// Keeps changed settings and hands them to those who need them.
    private func settingsChanged(from old: AppSettings) {
        if settings.sound != old.sound {
            studio?.apply(heardSound)
        }
        practice?.style = settings.style
        do {
            try store.save(settings: settings)
        } catch {
            problem = Problem(title: "The settings could not be saved", error: error)
        }
    }
}
