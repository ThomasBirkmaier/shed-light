import PracticeCore

/// What the drummer does in the library.
extension AppModel {
    /// Shows a song that the drummer picks from the library, and lets it play on if it is open already.
    ///
    /// - Parameter id: The song, or nothing for the one that comes with the app.
    func pick(_ id: LibrarySong.ID?) async {
        if practice != nil, openingSong == nil, settings.openSong == id {
            closeLibrary()
        } else if let id: LibrarySong.ID {
            await open(id)
        } else {
            await openDemo()
        }
    }

    /// Takes all songs that are ready out of the tray into the library and opens the first one.
    func takeSongs() async {
        guard let shelf: SongShelf, let tray: ImportTray else {
            return
        }
        do {
            var new: [LibrarySong.ID] = []
            for draft: ImportDraft in tray.ready {
                if let old: LibrarySong.ID = draft.replaced?.id, old == settings.openSong {
                    // Otherwise the end of a round could save what belongs to the files before.
                    practice?.stop()
                }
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
