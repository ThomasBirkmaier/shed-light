import Foundation
import PracticeCore

/// Everything that the picture of the notes and their recording shows, apart from the moment.
struct MatchContent: Equatable {
    /// The song.
    let song: PracticeCore.Song
    /// The song in the terms of the package that draws the notes.
    let picture: SongPicture
    /// Tells the picture from all others.
    let version: UUID
    /// How loud the recording is, or nothing until the app has listened to it.
    let outline: SoundOutline?
    /// The name of the part of the song that the recording holds.
    let soundName: String

    /// Compares only what can differ, because the comparison comes with every change of the page.
    static func == (first: Self, second: Self) -> Bool {
        first.version == second.version && (first.outline == nil) == (second.outline == nil)
            && first.soundName == second.soundName
    }
}
