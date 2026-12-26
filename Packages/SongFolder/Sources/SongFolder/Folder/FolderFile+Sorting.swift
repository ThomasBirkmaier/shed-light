import struct Foundation.URL

/// How the files in the folder get their order and their songs.
extension FolderFile {
    /// The file as the import knows it, where each folder keeps its files apart from those of the others.
    var importFile: ImportFile { ImportFile(url: url, kind: kind, album: place.folder) }

    /// An address that tells the file from the others in the folder.
    var url: URL { URL(filePath: "/\(place.path)") }

    /// The part of its song that the file surely holds, or nothing for a recording whose name does not say it.
    var namedPart: SongPart? { kind == .midi ? .score : PartName(place.name).part.map(SongPart.init) }

    /// The part of its song that the file most likely holds.
    public var likelyPart: SongPart { namedPart ?? .band }

    /// What keeps a file that is alone from being a song.
    var lack: WaitingFile.Reason { kind == .midi ? .noRecording : .noScore }

    /// Tells whether a file changed before another one; the path decides between two of the same second.
    static func isOlder(_ first: Self, _ second: Self) -> Bool {
        (first.version.second, first.place.path) < (second.version.second, second.place.path)
    }

    /// Splits the files of a folder into those that belong together by their names.
    ///
    /// Files come one after the other. So a file that is alone with one of another name can just as well be the first
    /// one of the next song. A name that says only the part, such as "Drums", fits any song, but only if there is no
    /// other one to choose.
    static func groups(of files: [Self]) -> [[Self]] {
        let named: [SongName: [Self]] = .init(
            grouping: files.filter { file in !file.place.namesOnlyPart }
        ) { file in SongName(of: file.place) }
        return named.count > 1 ? named.values + [files.filter(\.place.namesOnlyPart)] : [files]
    }
}
