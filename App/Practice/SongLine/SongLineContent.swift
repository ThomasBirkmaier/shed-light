import Foundation
import PracticeCore

/// Everything that decides how the line of the song looks, apart from what plays.
struct SongLineContent {
    /// The state of practicing that the line shows.
    let session: PracticeSession
    /// The song in the terms of the package that draws the notes.
    let picture: SongPicture
    /// Tells the picture from all others, because comparing two songs note by note takes too long.
    let version: UUID

    /// The fill that the drummer practices, or nothing if there is none.
    var chosenFill: SpotID? {
        session.stage == .fill ? session.spot?.id : nil
    }

    /// Returns the index of the section that stands out: the one of the loop, or else the one that plays.
    ///
    /// - Parameter position: The place that plays.
    /// - Returns: The index.
    func currentSection(at position: Position) -> Int {
        let song: Song = session.song
        switch session.stage {
        case .bars:
            return song.sectionIndex(at: session.loop.lowerBound)

        case .fill:
            return song.sectionIndex(at: session.spot?.range.lowerBound ?? session.loop.lowerBound)

        case .section:
            return session.sectionIndex

        case .song:
            return song.sectionIndex(at: position)
        }
    }
}
