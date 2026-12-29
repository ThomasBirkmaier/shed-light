import Foundation
import PracticeCore
import SongFolder

/// What the page of a song needs.
extension AppModel {
    /// Tells whether the drummer compares the notes of the open song with its recording at the moment.
    var isComparing: Bool { isMatching && isLibraryOpen }

    /// Puts a song on the screen behind the library, unless it is there already or on its way.
    func openBehindLibrary(_ id: LibrarySong.ID) async {
        let isNextOnItsWay: Bool = isGoingOn && openingSong != nil
        // The next song of a list must not take the place of the one that the drummer looks at.
        stay()
        guard practice == nil || isNextOnItsWay || (openingSong ?? settings.openSong) != id else {
            return
        }
        let isOther: Bool = settings.openSong != id
        if await load(id), isOther {
            // The drummer looks at another song and has not started a list.
            settings.openList = nil
        }
    }

    /// Shows the page of the open song, which leads back to the notes.
    func checkNotes() {
        guard let song: LibrarySong.ID = settings.openSong else {
            return
        }
        libraryPages = [.song(song)]
        comesFromNotes = true
        isLibraryOpen = true
    }

    /// Listens to the recording of a song for the picture of it: to the drums alone if they have a recording of their
    /// own, because their hits stand out most.
    func listen(to song: LibrarySong.ID, for model: MatchModel) async {
        do {
            if let files: SongFiles = try shelf?.files(of: song), let file: URL = files.drums ?? files.audio {
                try await model.listen(to: file)
            }
        } catch {
            problem = Problem(title: "The recording could not be read", error: error)
        }
    }
}
