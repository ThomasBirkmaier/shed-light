import CoreFoundation

/// The heights of the parts of the line of the song in points, from its upper edge.
struct SongLineHeights: Equatable {
    /// The room for the names of the sections.
    private static let names: CGFloat = 25

    /// The upper edge of the drawing; the sign for a loop lies above it.
    let top: CGFloat = 14
    /// The height of the whole line.
    let line: CGFloat
    /// The empty room at the lower edge, which is there if the line ends at the edge of the display.
    let foot: CGFloat

    /// The height of the drawing.
    var drawing: CGFloat { max(0, base - top) }
    /// The lower edge of the drawing.
    var base: CGFloat { namesEnd - Self.names }
    /// The lower edge of the names.
    var namesEnd: CGFloat { line - foot }
}
