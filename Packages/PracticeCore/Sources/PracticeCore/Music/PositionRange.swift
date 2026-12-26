/// A stretch of a song that holds its start but not its end.
public typealias PositionRange = Range<Position>

// swift-format wants the access level at the member, not at the extension.
// swiftlint:disable:next extension_access_modifier
extension PositionRange {
    /// The length of the stretch in ticks.
    public var length: Int { lowerBound.distance(to: upperBound) }
}
