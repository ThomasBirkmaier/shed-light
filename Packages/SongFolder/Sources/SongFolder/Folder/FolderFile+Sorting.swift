import struct Foundation.URL

/// How the files in the folder get their order and their songs.
extension FolderFile {
    /// The file as the import knows it, where each folder keeps its files apart from those of the others.
    var importFile: ImportFile { ImportFile(url: url, kind: kind, album: place.folder) }

    /// An address that tells the file from the others in the folder.
    var url: URL { URL(filePath: "/\(place.path)") }

    /// The part of its song that the file surely holds, or nothing for a recording whose name does not say it.
    var namedPart: SongPart? { kind == .midi ? .score : PartName(place.name).part.map(SongPart.init) }

    /// Tells whether a file changed before another one; the path decides between two of the same second.
    static func isOlder(_ first: Self, _ second: Self) -> Bool {
        (first.version.second, first.place.path) < (second.version.second, second.place.path)
    }
}
