/// A place in a song that is worth practising: a fill.
public struct Spot: Hashable, Identifiable, Sendable {
    /// Tells the fill from the others of its song.
    public let id: SpotID

    /// The number among the fills of the song, counted from 1.
    public let number: Int

    /// The stretch of the song that the fill covers.
    public let range: PositionRange

    /// The index of the section that the fill belongs to.
    public let sectionIndex: Int

    /// The index of the practice bar that holds the start of the fill.
    public let barIndex: Int

    /// The beat of that bar at which the fill starts, counted from 1.
    public let beat: Int

    /// Tells whether the next section starts where the fill ends.
    public let leadsToNextSection: Bool

    /// The first fill of the song with nearly the same strokes, or nothing if this fill is the first.
    public let twin: SpotID?
}
