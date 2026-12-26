/// A place in a song that is worth practising: a fill, a transition or a loop of the drummer's own.
public struct Spot: Hashable, Identifiable, Sendable {
    /// Tells the place from the others of its song.
    public let id: SpotID

    /// The number among the places of the same kind, counted from 1.
    public let number: Int

    /// The stretch of the song that the place covers; it is empty for a transition.
    public let range: PositionRange

    /// The index of the section that the place belongs to.
    ///
    /// A transition belongs to the section before it.
    public let sectionIndex: Int

    /// The index of the practice bar that holds the start of the place.
    public let barIndex: Int

    /// The beat of that bar at which the place starts, counted from 1.
    public let beat: Int

    /// Tells whether the next section starts where the place ends.
    public let leadsToNextSection: Bool

    /// The first fill of the song with nearly the same strokes, or nothing if this fill is the first.
    public let twin: SpotID?

    /// All fills of the song that share their progress with this place, in the order of the song.
    ///
    /// The place itself is among them, and so are the fills that the drummer removed, because they can come back.
    let group: [SpotID]

    /// The kind of the place.
    public var kind: SpotKind { id.kind }
}
