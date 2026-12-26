import PracticeCore
import SongFolder

/// Finds and adds songs by the names of their files.
extension Library {
    /// Returns the songs of the album with a name; there are none if no album has it.
    func songs(inAlbumNamed name: String) -> [LibrarySong] {
        albums.first { album in album.name == name }.map { album in songs(album.songs) } ?? []
    }

    /// Returns the name of the album that a song stands in, or nothing for a single song.
    func albumName(of song: LibrarySong.ID) -> String? {
        albums.first { album in album.songs.contains(song) }?.name
    }

    /// Adds a song that takes the place of no other one, also if its files have the name of another song.
    ///
    /// - Parameters:
    ///   - files: The files of the song.
    ///   - summary: What the list shows about the song.
    /// - Returns: The identity of the song.
    mutating func addSong(_ files: SongFiles, summary: SongSummary) -> LibrarySong.ID {
        let album: Album.ID? = files.album.map { name in self.album(named: name) }
        let neighbors: [LibrarySong] = files.album.map(songs(inAlbumNamed:)) ?? singles
        let taken: Set<String> = Set(neighbors.map(\.fileName))
        var name: String = files.name
        var number: Int = 1
        while taken.contains(name) {
            number += 1
            name = "\(files.name) \(number)"
        }
        return importSong(fileName: name, summary: summary, into: album)
    }

    /// Puts a song into the album with a name, or makes it a single.
    ///
    /// The album that it leaves goes away with its last song, because it stood for a folder that is gone.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - name: The name of the album, which the library gets if it does not have it, or nothing for a single.
    mutating func move(_ song: LibrarySong.ID, toAlbumNamed name: String?) {
        let old: Album? = albums.first { album in album.songs.contains(song) }
        guard old?.name != name else {
            return
        }
        move(song, to: name.map { name in album(named: name) }, at: .max)
        if let old: Album, songs(inAlbumNamed: old.name).isEmpty {
            remove(album: old.id)
        }
    }
}
