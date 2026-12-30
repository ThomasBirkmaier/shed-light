import PracticeCore

/// What the drummer does in the library.
extension AppModel {
    /// The title of the open song, which the drummer can change while the song is open.
    var title: String {
        openSong.flatMap { id in shelf?.library.song(id)?.title } ?? practice?.title ?? ""
    }

    /// Opens the song of the last time, or else the one that comes with the app.
    ///
    /// Without its sound, the app can open none. Then the library is there, and the drummer still reads why.
    func openFirstSong() async {
        guard studio != nil else {
            isLibraryOpen = true
            return
        }
        if let song: LibrarySong.ID = settings.openSong {
            await open(song)
        }
        if practice == nil {
            await openDemo()
        }
    }

    /// Opens a song of the library, or goes on at the same place if it was open with other files.
    func open(_ id: LibrarySong.ID) async {
        if await load(id) {
            closeLibrary()
        }
    }

    /// Opens the song that comes with the app, or the library if no song can be open.
    func openDemo() async {
        if await loadDemo() {
            closeLibrary()
        } else if practice == nil {
            isLibraryOpen = true
        }
    }

    /// Puts a song of the library on the screen and tells whether that worked.
    @discardableResult
    func load(_ id: LibrarySong.ID) async -> Bool {
        await load(id) { true }
    }

    /// Shows a song that the drummer picks from the library, and lets it play on if it is open already.
    ///
    /// - Parameters:
    ///   - id: The song, or nothing for the one that comes with the app.
    ///   - list: The album or the playlist whose next song follows, or nothing if none should.
    func pick(_ id: LibrarySong.ID?, from list: OpenList?) async {
        let isOpen: Bool
        // The open song can just be on its way back with new files.
        if practice != nil, settings.openSong == id, openingSong == nil || openingSong == id {
            isOpen = true
        } else if let id: LibrarySong.ID {
            isOpen = await load(id)
        } else {
            isOpen = await loadDemo()
        }
        if isOpen {
            settings.openList = list
            if libraryPages.last?.isList ?? true {
                // Else the drummer has opened another page while the song got ready.
                closeLibrary()
            }
        }
    }

    /// Reads the open song again after its files or its drum map changed, and goes on at the same place.
    func reopen() async {
        guard let song: LibrarySong.ID = openingSong ?? settings.openSong else {
            return
        }
        let old: PracticeModel? = practice
        old?.stop()
        old?.isClosing = true
        defer { old?.isClosing = false }
        await load(song)
    }

    /// Shows the practice screen, unless new songs came in while the app was opening one.
    func closeLibrary() {
        if tray == nil {
            isLibraryOpen = false
            if comesFromNotes {
                // The next visit starts in the library again.
                comesFromNotes = false
                libraryPages = []
            }
        }
    }

    /// Takes all songs that are ready out of the tray into the library and opens the first one.
    func takeSongs() async {
        guard let shelf: SongShelf, let tray: ImportTray else {
            return
        }
        while tray.isOutdated {
            // The folder in iCloud Drive has brought new files of a song that waits here.
            await tray.update()
        }
        guard self.tray === tray, !tray.ready.isEmpty else {
            // The drummer went back in the meantime, or the tray says why the app cannot use the files.
            return
        }
        var retired: PracticeModel?
        do {
            var new: [LibrarySong.ID] = []
            for draft: ImportDraft in tray.ready {
                let isOpen: Bool = draft.replaced.map { old in old.id == settings.openSong } ?? false
                let old: PracticeModel? = isOpen ? practice : nil
                old?.stop()
                new += [try shelf.add(draft, drumMap: tray.drumMap)].compactMap(\.self)
                // The song that is still on the screen belongs to the files before.
                old?.retire()
                retired = old ?? retired
                tray.drop(draft)
            }
            // The tray goes with its page.
            libraryPages.removeAll(where: \.isNewFiles)
            if let first: LibrarySong.ID = new.first {
                await open(first)
            }
            if tray.replacedSong != nil, !isLibraryOpen {
                // The page of the song has done its work.
                libraryPages = []
            }
        } catch {
            problem = Problem(title: "The song could not be saved", error: error)
        }
        if let retired: PracticeModel, retired === practice {
            // Another song could not come in, and nothing would keep what the drummer does in the open one.
            await reopen()
        }
    }

    /// Deletes a song; if it is open, the song that comes with the app takes its place.
    func remove(_ id: LibrarySong.ID) async {
        if id == openingSong || id == settings.openSong {
            await loadDemo()
        }
        do {
            try shelf?.remove(id)
            settings.forget(id)
            await keeper?.leaveOut(id)
        } catch {
            problem = Problem(title: "The song could not be deleted", error: error)
        }
    }

    /// Gives an album another name, or tells why that did not work.
    func renameAlbum(_ album: Album.ID, to name: String) {
        do {
            try shelf?.rename(album, to: name)
        } catch {
            problem = Problem(title: "The album could not be renamed", error: error)
        }
    }

    /// Adds a playlist without songs, or tells why that did not work.
    ///
    /// - Returns: The identity of the playlist, or nothing if the app could not save it.
    func addPlaylist(named name: String) -> Gig.ID? {
        var playlist: Gig.ID?
        changeLibrary { library in playlist = library.addGig(named: name) }
        return playlist.flatMap { id in
            shelf?.library.playlist(id)?.id
        }
    }

    /// Changes titles, albums and playlists, or tells why that did not work.
    func changeLibrary(_ change: (inout Library) -> Void) {
        guard let shelf: SongShelf else {
            reportMissingLibrary()
            return
        }
        do {
            try shelf.change(change)
        } catch {
            problem = Problem(title: "The library could not be saved", error: error)
        }
    }

    /// Tells why there is no library, each time that the drummer wants to add something to it.
    func reportMissingLibrary() {
        if let libraryProblem: Problem {
            problem = libraryProblem
        }
    }

    /// Tells whether the drums of a song have a recording of their own.
    func hasDrumRecording(_ song: LibrarySong.ID) -> Bool { shelf?.hasDrumRecording(song) ?? false }

    /// Deletes the recording of the drums, or tells why that did not work.
    func removeDrumRecording(of song: LibrarySong.ID) async {
        do {
            try shelf?.removeDrumRecording(of: song)
        } catch {
            problem = Problem(title: "The drum recording could not be deleted", error: error)
        }
        if settings.openSong == song {
            await reopen()
        }
    }
}
