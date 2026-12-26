import Foundation
import Notation
import PracticeCore

/// Everything that decides how the overview looks, apart from the time that plays.
struct OverviewContent: Equatable {
    /// A section of the song.
    struct Section: Equatable {
        /// The name that a drummer reads.
        let name: String
        /// The indices of its bars.
        let bars: Range<Int>
        /// The groove, which decides the color.
        let groove: Groove?
    }

    /// The song in the terms of the package that draws the notes.
    let picture: SongPicture
    /// Tells the picture from all others, because comparing two songs note by note takes too long.
    let version: UUID
    /// The sections of the song.
    let sections: [Section]
    /// The number of bars in a line, or nothing if the whole song has to fit the screen.
    let barsPerLine: Int?
    /// The marked bars, or nothing if none are.
    let selection: ClosedRange<Int>?

    /// Tells whether two overviews look the same.
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.version == rhs.version && lhs.sections == rhs.sections && lhs.barsPerLine == rhs.barsPerLine
            && lhs.selection == rhs.selection
    }

    /// Tells whether two overviews show the same song with bars of the same size.
    func hasSamePlaces(as other: Self?) -> Bool {
        version == other?.version && sections == other?.sections && barsPerLine == other?.barsPerLine
    }

    /// Lays out the song for a stage with the given size in points.
    func map(width: Double, height: Double) -> SongMap {
        SongMap(
            sections: sections.map(\.bars),
            barsPerLine: barsPerLine,
            stage: Stage(width: width, height: height, barsPerRow: nil)
        )
    }
}
