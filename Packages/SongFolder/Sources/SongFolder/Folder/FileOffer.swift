/// A file in the folder with the part of a song that it holds.
struct FileOffer {
    /// The file.
    let file: FolderFile
    /// The part of the song.
    let part: SongPart
    /// When somebody chose the file for this part, in seconds since 1970, or nothing if only its name says it.
    let choice: Int?

    /// The time that counts in a comparison with other files, because a choice makes a file as good as new.
    var second: Int { max(file.version.second, choice ?? .min) }
    /// Tells whether somebody chose the file for a part that its name does not say.
    var isFreeChoice: Bool { choice != nil && !isNamed }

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
        return first.isNamed == second.isNamed ? isOlder(first, than: second) : second.isNamed
    }

    /// Tells whether a file is older than another one for the same part.
    ///
    /// In the same second, the later choice counts more and then the path decides.
    static func isOlder(_ first: Self, than second: Self) -> Bool {
        (first.second, first.choice ?? .min, first.file.place.path)
            < (second.second, second.choice ?? .min, second.file.place.path)
    }
}
