public import struct Foundation.UUID

/// A song whose files or whose drum map the drummer has put into another folder.
public struct SongMove: Hashable, Sendable {
    /// The song.
    public let song: UUID
    /// The names of the albums in whose folders the files stood before, with nothing for the top.
    ///
    /// These are several while the drummer moves one file after the other. A song that is in none of these albums got
    /// its album from the drummer and stays there.
    public let oldAlbums: Set<String?>
    /// The name of the album now, or nothing if the files stand at the top.
    public let newAlbum: String?
    /// The names of the folders around all files now, from the outermost to the innermost.
    public let newFolders: [String]

    /// The names of the folders around all files before.
    let oldFolders: [String]

    /// Tells whether the files stand in the folder of another album now.
    public var changesAlbum: Bool { oldAlbums != [newAlbum] }
    /// Tells whether the files stand in another folder now, of the same album or of another one.
    var changesFolders: Bool { changesAlbum || oldFolders != newFolders }

    /// Compares the places of the files that a song uses, or returns nothing if they stand in several albums now.
    init?(of song: UUID, from old: [FilePlace], to new: [FilePlace]) {
        let albums: Set<String?> = .init(new.map(\.album))
        guard !old.isEmpty, let album: String? = albums.first, albums.count == 1 else {
            return nil
        }
        self.song = song
        oldAlbums = Set(old.map(\.album))
        newAlbum = album
        oldFolders = Self.folders(around: old)
        newFolders = Self.folders(around: new)
    }

    /// Returns the names of the folders that all files have in common.
    private static func folders(around places: [FilePlace]) -> [String] {
        places.dropFirst().reduce(places.first?.folders ?? []) { common, place in
            zip(common, place.folders).prefix { first, second in first == second }.map(\.0)
        }
    }
}
