import PracticeCore

/// The changes of the library.
extension AppModel {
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
}
