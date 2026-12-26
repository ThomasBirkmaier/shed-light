/// The bars that the drummer marked in a song.
public struct Marking: Hashable, Sendable {
    /// The indices of the marked practice bars.
    public let bars: Range<Int>

    /// Tells whether the marking repeats, or does so again once the section that repeats is released.
    public let isOn: Bool
}
