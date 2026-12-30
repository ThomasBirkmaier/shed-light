import PracticeCore
import SongFolder

/// Finds the songs of the library that the folder has to do with.
extension FolderIntake {
    /// Finds the songs from the folder with keys that no drum map knows, because nobody was asked about them.
    func songsWithUnknownKeys() async -> [LibrarySong] {
        var songs: [LibrarySong] = []
        for song: LibrarySong in shelf.library.songs where memory.songs(below: []).contains(song.id) {
            let ownMap: DrumMap? = try? shelf.record(of: song.id).drumMap
            let map: DrumMap = ownMap ?? shelf.library.drumMap
            // A song that the app cannot read tells its reason when the drummer opens it.
            let keys: [UInt8: Int] = (try? await shelf.strokes(of: song.id)) ?? [:]
            if keys.keys.contains(where: { key in map.instruments[key] == nil }) {
                songs.append(song)
            }
        }
        return songs
    }

    /// Finds the song with the name that did not come from the folder, because the drummer has imported it by hand.
    ///
    /// If several such songs have the name, nobody can tell which one the files are for, so it returns none of them.
    func importedSong(named name: String, in album: String?) -> EarlierVersion? {
        let library: Library = shelf.library
        let known: Set<LibrarySong.ID> = memory.songs(below: [])
        // A song in another album is another one, also if the new files belong to none.
        let neighbors: [LibrarySong] = album.map(library.songs(inAlbumNamed:)) ?? []
        let namesakes: [[LibrarySong]] = [neighbors, library.singles].map { songs in
            songs.filter { song in
                !known.contains(song.id) && PartName.areOfSameSong(song.fileName, name)
            }
        }
        guard let fitting: [LibrarySong] = namesakes.first(where: { songs in !songs.isEmpty }),
            let song: LibrarySong = fitting.first, fitting.count == 1
        else {
            return nil
        }
        return shelf.earlierVersion(of: song.id)
    }
}
