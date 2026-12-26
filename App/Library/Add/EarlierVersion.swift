import Foundation
import PracticeCore

/// A song of the library whose files have the same name as new ones.
struct EarlierVersion: Equatable {
    /// The identity of the song.
    let id: LibrarySong.ID
    /// The title of the song.
    let title: String
    /// The recording of the song, or nothing if it has none.
    let audio: URL?
}
