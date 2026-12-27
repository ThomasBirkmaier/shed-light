/// The place of a file below the folder of the app, such as "Album/Song.mid".
public struct FilePlace: Hashable, Sendable {
    /// The sign between two folders in a path.
    private static let separator: String = "/"

    /// The names of the folders from the outermost to the innermost, none for a file at the top.
    public let folders: [String]
    /// The name of the file with its extension.
    public let fileName: String

    /// The name of the file without its extension.
    public var name: String {
        fileName.lastIndex(of: ".").map { dot in String(fileName[..<dot]) } ?? fileName
    }
    /// The name of the outermost folder, which stands for an album, or nothing for a file at the top.
    public var album: String? { folders.first }
    /// The path of the innermost folder, which is empty for a file at the top.
    public var folder: String { folders.joined(separator: Self.separator) }
    /// Tells whether the name says which part of a song the file holds, but not of which song.
    var namesOnlyPart: Bool { PartName(name).song.isEmpty }
    /// The whole path below the folder of the app.
    public var path: String { (folders + [fileName]).joined(separator: Self.separator) }

    /// Reads a path below the folder of the app, or returns nothing if it names no file.
    public init?(path: String) {
        let parts: [String] = path.split(separator: Self.separator).map(String.init)
        guard let last: String = parts.last else {
            return nil
        }
        folders = parts.dropLast()
        fileName = last
    }

    /// Tells whether a place comes before another one in a list, so that every run has the same order.
    static func areInOrder(_ first: Self, _ second: Self) -> Bool { first.path < second.path }

    /// Tells whether another file in the same folder has exactly the same name, whatever its extension says.
    func isNamesake(of other: Self) -> Bool {
        folder == other.folder && name.lowercased() == other.name.lowercased()
    }
}
