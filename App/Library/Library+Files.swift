import PracticeCore
import SongFolder

/// Finds and adds songs by the names of their files.
extension Library {
    /// Returns a name for the files of a song that those of no neighbor have.
    private static func freeName(_ wanted: String, among neighbors: [LibrarySong]) -> String {
        let taken: Set<String> = Set(neighbors.map(\.fileName))
        var name: String = wanted
        var number: Int = 1
        while taken.contains(name) {
            number += 1
            name = "\(wanted) \(number)"
        }
        return name
    }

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
    ///   - hasNamesake: Whether the files could have taken the place of a song, which can stand anywhere.
    ///   - summary: What the list shows about the song.
    /// - Returns: The identity of the song.
    mutating func addSong(
        _ files: SongFiles,
        hasNamesake: Bool,
        summary: SongSummary
    ) -> LibrarySong.ID {
        let album: Album.ID? = files.album.map { name in self.album(named: name) }
        let neighbors: [LibrarySong] = files.album.map(songs(inAlbumNamed:)) ?? singles
        return importSong(
            fileName: Self.freeName(files.name, among: hasNamesake ? songs : neighbors),
            summary: summary,
            into: album
        )
    }

    /// Gives the files of a song another common name, with a number if the files of a neighbor have it already.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - name: The name.
    ///   - hasOwnTitle: Tells whether the title does not come from the files, so that it stays.
    mutating func renameFiles(of song: LibrarySong.ID, toFree name: String, hasOwnTitle: Bool) {
        let neighbors: [LibrarySong] = albumName(of: song).map(songs(inAlbumNamed:)) ?? singles
        renameFiles(
            of: song,
            to: Self.freeName(name, among: neighbors.filter { other in other.id != song }),
            hasOwnTitle: hasOwnTitle
        )
    }

    /// Puts a song into the album with a name, or makes it a single.
    ///
    /// The album that it leaves goes away with its last song, because it stood for a folder that is gone. The new
    /// album then gets its picture if it has none, because it mostly is the same one with another name.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - name: The name of the album, which the library gets if it does not have it, or nothing for a single.
    mutating func move(_ song: LibrarySong.ID, toAlbumNamed name: String?) {
        let old: Album? = albums.first { album in album.songs.contains(song) }
        guard old?.name != name else {
            return
        }
        let new: Album.ID? = name.map { name in album(named: name) }
        move(song, to: new, at: .max)
        if let old: Album, songs(inAlbumNamed: old.name).isEmpty {
            if let new: Album.ID, album(new)?.picture == nil {
                setPicture(old.picture, ofAlbum: new)
            }
            remove(album: old.id)
        }
    }
}
