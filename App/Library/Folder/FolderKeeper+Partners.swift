import SongFolder

extension FolderKeeper {
    /// Finds the files without a song that can make a new one together with a file.
    func partners(of file: FolderFile) -> [FolderFile] {
        unplaced.filter { other in (other.kind == .midi) != (file.kind == .midi) }
    }
}
