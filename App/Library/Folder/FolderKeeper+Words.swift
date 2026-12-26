import SongFolder

extension FolderKeeper {
    /// How the folder is, or nothing if there is nothing to say.
    var summary: String? {
        if state == .missing {
            return "Off"
        }
        if problem != nil {
            return "Problem"
        }
        // The drummer knows about deleted songs, and two formats of the same recording need nothing.
        let count: Int = waiting.count { file in file.reason != .deleted && file.reason != .surplus }
        return count == 0 ? nil : "\(count.counting("file")) waiting"
    }
}
