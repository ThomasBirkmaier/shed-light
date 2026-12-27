public import struct Foundation.Date
public import struct Foundation.UUID

/// New files of one song, which come into the library together.
public struct SongChange: Hashable, Sendable {
    /// The song that gets a new version, or nothing for a new song.
    public let song: UUID?
    /// The name of the song as its files write it.
    public let name: String
    /// The name of the album that the files stand for, or nothing for a single song.
    public let album: String?
    /// The new files by what they are for the song; what is missing stays as it is.
    public let files: [SongPart: FolderFile]

    /// When the drummer or the app by the content chose the file for a part, whatever its name says.
    ///
    /// The time is in whole seconds since 1970. A file that somebody exports after it can take the place of the chosen
    /// one, but no older file can.
    let choices: [SongPart: Int]

    /// The first path of the files, which gives several changes their order.
    var firstPath: String { files.values.map(\.place.path).min() ?? "" }
    /// Tells whether all files are on the iPhone.
    var isHere: Bool { files.values.allSatisfy(\.isHere) }

    /// Describes new files of a song.
    init(
        song: UUID?,
        name: String,
        album: String?,
        files: [SongPart: FolderFile],
        choices: [SongPart: Int]
    ) {
        self.song = song
        self.name = name
        self.album = album
        self.files = files
        self.choices = choices
    }

    /// Gives files to a song whatever their names say.
    ///
    /// - Parameters:
    ///   - files: The files by what they are for the song.
    ///   - song: The song that gets the files, or nothing for a new song.
    public init(_ files: [SongPart: FolderFile], for song: UUID?) {
        self.init(
            song: song,
            name: (files[.band] ?? files[.drums] ?? files[.score])?.importFile.songTitle ?? "",
            album: (files[.score] ?? files.values.first)?.place.album,
            files: files,
            choices: [:]
        )
    }

    /// Returns the change as the drummer chose it at a time.
    public func chosen(at time: Date) -> Self {
        chosen(at: Int(exactly: time.timeIntervalSince1970.rounded(.up)) ?? 0)
    }

    /// Returns the change as somebody chose it in a second since 1970.
    func chosen(at second: Int) -> Self {
        Self(song: song, name: name, album: album, files: files, choices: files.mapValues { _ in second })
    }

    /// Tells whether two changes cannot both come true, because they share a file or the same part of a song.
    public func excludes(_ other: Self) -> Bool {
        let sharesPart: Bool = !Set(files.keys).isDisjoint(with: other.files.keys)
        let places: Set<FilePlace> = .init(files.values.map(\.place))
        let sharesFile: Bool = other.files.values.contains { file in places.contains(file.place) }
        return sharesFile || sharesPart && song != nil && song == other.song
    }

    /// Returns the change with the files as they are now, or nothing if one of them is missing.
    ///
    /// The drummer decides about a file, not about one version of it: an export grows under its name until it is done.
    func updated(to current: [FolderFile]) -> Self? {
        let now: [SongPart: FolderFile] = files.compactMapValues { file in
            current.first { other in other.place == file.place && other.kind == file.kind }
        }
        return now.count == files.count
            ? Self(song: song, name: name, album: album, files: now, choices: choices) : nil
    }
}
