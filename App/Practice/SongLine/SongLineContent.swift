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

    /// Returns the bar that plays and the number of bars of its section, such as `3 / 8`.
    ///
    /// - Parameter position: The place that plays.
    /// - Returns: The two numbers, or nothing if another section than the one that plays stands out.
    func bar(at position: Position) -> String? {
        let song: Song = session.song
        let index: Int = song.sectionIndex(at: position)
        return index == currentSection(at: position)
            ? "\(song.barNumber(at: position)) / \(song.sections[index].bars.count)" : nil
    }
}
