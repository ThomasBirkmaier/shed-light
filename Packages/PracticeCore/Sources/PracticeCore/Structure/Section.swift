/// A part of a song that starts at a marker.
public struct Section: Hashable, Sendable {
    /// The number of the section in the song, counted from 0.
    public let index: Int

    /// The name of the marker, or nothing for a section without a named marker.
    public let name: String?

    /// The number among the sections with the same name, counted from 1.
    public let occurrence: Int

    /// The stretch of the song that the section covers.
    public let range: PositionRange

    /// The indices of the practice bars that the section covers.
    public let bars: Range<Int>

    /// The groove of the section, or nothing if it holds only fills or no strokes.
    ///
    /// Sections with the same groove have nearly the same beat; cymbals do not count.
    public let groove: Groove?
}
