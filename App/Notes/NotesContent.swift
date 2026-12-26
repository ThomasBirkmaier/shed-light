import Foundation
import Notation
import PracticeCore

/// Everything that decides how the stage looks, apart from the time that plays.
struct NotesContent: Equatable {
    /// The numbers of bars in a row that a drummer can choose.
    static let barCounts: [Int] = [2, 4, 8] // swiftlint:disable:this no_magic_numbers - The choices.

    /// The song in the terms of the package that draws the notes.
    let picture: SongPicture
    /// Tells the picture from all others, because comparing two songs note by note takes too long.
    let version: UUID
    /// The part of the song that the stage shows.
    let range: PositionRange
    /// The place that the drummer practices, which the stage marks like a fill, or nothing for a longer part.
    let target: PositionRange?
    /// Which notes the stage shows.
    let visibility: Excerpt.Visibility
    /// The way in which the notes are drawn.
    let style: NotationStyle
    /// The number of bars that the drummer wants in a row, or nothing if the size of the stage decides.
    let barsPerRow: Int?

    /// Tells whether two stages look the same.
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.version == rhs.version && lhs.range == rhs.range && lhs.target == rhs.target
            && lhs.visibility == rhs.visibility && lhs.style == rhs.style && lhs.barsPerRow == rhs.barsPerRow
    }

    /// Splits the part of the song into rows for a stage with the given size in points.
    func layout(width: Double, height: Double) -> StageLayout {
        let fills: [Range<Double>] = picture.fills + [target?.sixteenths].compactMap(\.self)
        return StageLayout(
            excerpt: Excerpt(
                range: range.sixteenths,
                measures: picture.measures,
                fills: Array(Set(fills)).sorted { first, second in first.lowerBound < second.lowerBound },
                visibility: visibility
            ),
            score: picture.score,
            stage: Stage(width: width, height: height, barsPerRow: barsPerRow),
            style: style
        )
    }
}
