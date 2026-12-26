import PracticeCore

/// Keeps the data of the app from one start to the next.
protocol AppStore: AnyObject {
    /// Reads the settings, or returns nothing if none were saved yet.
    func settings() throws -> AppSettings?

    /// Saves the settings.
    func save(settings: AppSettings) throws

    /// Reads the changes and the progress in the demo song, or returns nothing if none were saved yet.
    func demoRecord() throws -> SongRecord?

    /// Saves the changes and the progress in the demo song.
    func save(demoRecord: SongRecord) throws
}
