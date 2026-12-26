import PracticeCore

/// Finds and adds songs by the names of their files.
extension Library {
    /// Returns the songs of the album with a name; there are none if no album has it.
    func songs(inAlbumNamed name: String) -> [LibrarySong] {
        albums.first { album in album.name == name }.map { album in songs(album.songs) } ?? []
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
}
