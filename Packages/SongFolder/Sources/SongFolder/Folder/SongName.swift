/// What the files of one song have in common: their folder and their name without the part.
struct SongName: Hashable {
    /// The path of the folder.
    private let folder: String
    /// What the names have in common.
    private let key: String

    /// Reads the place of a file.
    init(of place: FilePlace) {
        folder = place.folder
        key = PartName(place.name).songKey
    }
}
