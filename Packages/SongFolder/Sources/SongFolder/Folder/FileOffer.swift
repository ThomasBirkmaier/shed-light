/// A file in the folder with the part of a song that it holds.
struct FileOffer {
    /// The file.
    let file: FolderFile
    /// The part of the song.
    let part: SongPart

    /// Tells whether the name of the file says this part.
    private var isNamed: Bool { file.namedPart == part }
    /// Tells whether the name of the file says another part.
    private var isMisnamed: Bool { file.namedPart != nil && !isNamed }

    /// Tells whether another file for the same part counts more: one that names this part, or else the newer one.
    ///
    /// A file that names another part counts least.
    static func isWeaker(_ first: Self, than second: Self) -> Bool {
        guard first.isMisnamed == second.isMisnamed else {
            return first.isMisnamed
        }
        return first.isNamed == second.isNamed
            ? FolderFile.isOlder(first.file, second.file) : second.isNamed
    }
}
