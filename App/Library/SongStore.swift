import PracticeCore

/// Keeps the songs of the drummer from one start of the app to the next.
protocol SongStore: AnyObject {
    /// Reads the list of the songs, or returns nothing if none was saved yet.
    func library() throws -> Library?

    /// Saves the list of the songs.
    func save(library: Library) throws

    /// Reads the changes and the progress in a song, or returns nothing if none were saved yet.
    func record(of song: LibrarySong.ID) throws -> SongRecord?

    /// Saves the changes and the progress in a song.
    func save(_ record: SongRecord, of song: LibrarySong.ID) throws

    /// Finds the files of a song.
    func files(of song: LibrarySong.ID) throws -> SongFiles

    /// Copies files into the store, where they take the place of the earlier files of the song.
    ///
    /// Without a new recording, the song keeps the one that it has. A new recording alone comes with the MIDI file that
    /// the store holds already.
    func take(_ files: SongFiles, for song: LibrarySong.ID) throws

    /// Deletes everything that belongs to a song.
    func remove(_ song: LibrarySong.ID) throws
}
