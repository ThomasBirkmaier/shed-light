import Foundation
import PracticeCore
import SongFolder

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

    /// Copies files into the store, where they take the place of the earlier files of the song, together with the
    /// changes and the progress that fit them.
    ///
    /// If that fails, the song stays as it was.
    ///
    /// Without a new recording of the band or of the drums, the song keeps the one that it has. New recordings alone
    /// come with the MIDI file that the store holds already.
    func take(_ files: SongFiles, with record: SongRecord, for song: LibrarySong.ID) throws

    /// Keeps the names that the files of a song have outside of the store.
    func save(_ names: FileNames, of song: LibrarySong.ID) throws

    /// Deletes the recording of the drums, if the song has one of its own.
    func removeDrums(of song: LibrarySong.ID) throws

    /// Reads the file of a picture that the drummer gave to an album or a song.
    func picture(_ id: UUID) throws -> Data

    /// Saves the file of a picture.
    func save(picture: Data, as id: UUID) throws

    /// Deletes a picture.
    func removePicture(_ id: UUID) throws

    /// Deletes everything that belongs to a song.
    func remove(_ song: LibrarySong.ID) throws
}
