import PracticeCore
import SongFolder

/// A song of the library that new files can be a later version of.
struct EarlierVersion: Equatable {
    /// The identity of the song.
    let id: LibrarySong.ID
    /// The name that the files of the song had when it came into the library.
    let name: String
    /// The title of the song.
    let title: String
    /// The files of the song, or nothing if the app cannot find them.
    var files: SongFiles?
    /// How often the files of the song had changed since the app started.
    var fileChanges: Int
    /// The drum of each key in this song, or nothing if the song uses the drum map for all songs.
    let drumMap: DrumMap?
    /// The place of the MIDI file in the recording.
    let placement: SongPlacement
}
