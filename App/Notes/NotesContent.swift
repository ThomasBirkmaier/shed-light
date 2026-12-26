import Foundation
import Notation

/// Everything that decides how the notes look, apart from what plays and from the view of the song.
struct NotesContent: Equatable {
    /// The song in the terms of the package that draws the notes.
    let picture: SongPicture
    /// Tells the picture from all others, because comparing two songs note by note takes too long.
    let version: UUID
    /// Which notes the stage shows.
    let visibility: Visibility
    /// The way in which the notes are drawn.
    let style: NotationStyle

    /// Tells whether two stages look the same.
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.version == rhs.version && lhs.visibility == rhs.visibility && lhs.style == rhs.style
    }
}
