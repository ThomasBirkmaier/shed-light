import SongFolder

/// Keeps what the library took from the folder in iCloud Drive from one start of the app to the next.
protocol FolderStore: AnyObject {
    /// Reads what the library took, or returns nothing if none was saved yet.
    func folderMemory() throws -> FolderMemory?

    /// Saves what the library took.
    func save(folderMemory: FolderMemory) throws

    /// Reads what the app heard in the recordings of the folder, or returns nothing if none was saved yet.
    func folderHearing() throws -> FolderHearing?

    /// Saves what the app heard.
    func save(folderHearing: FolderHearing) throws
}
