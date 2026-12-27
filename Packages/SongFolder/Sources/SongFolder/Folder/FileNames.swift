import struct Foundation.URL

/// The names of the files of a song, from which the song gets its own name.
public struct FileNames: Hashable, Sendable {
    /// The names with their extensions, by what the files are for the song.
    public let byPart: [SongPart: String]

    /// Takes the names of the files of a song.
    public init(_ names: [SongPart: String]) {
        byPart = names
    }

    /// Returns the name of the song that the name of a file says.
    private static func songTitle(in name: String) -> String {
        ImportFile(url: URL(filePath: "/\(name)"), kind: .audio, album: nil).songTitle
    }

    /// Finds the new name of a song whose files have got these names.
    ///
    /// The drummer renames one file after the other, so the song keeps its name until no file has it any more. A song
    /// that has its name from somewhere else keeps it, too.
    ///
    /// - Parameters:
    ///   - name: The name of the song until now.
    ///   - old: The names of the files until now.
    /// - Returns: The new name, or nothing if the song keeps the one that it has.
    public func newName(ofSong name: String, after old: Self) -> String? {
        let titles: [SongPart: String] = byPart.mapValues(Self.songTitle)
        guard !titles.values.contains(name) else {
            return nil
        }
        // The other files never told the name of the song, because the drummer chose them by hand.
        return [SongPart.band, .drums, .score]
            .filter { part in old.byPart[part].map(Self.songTitle) == name }
            .compactMap { part in titles[part] }
            .first
    }
}
