/// A place in a song, counted in musical time from its start.
///
/// Every MIDI resolution in common use divides `ticksPerQuarter`, so positions stay exact, and a song that is
/// exported again with another resolution keeps its positions.
public struct Position: Hashable, Comparable, Codable, Sendable {
    /// The number of ticks in a quarter note.
    public static let ticksPerQuarter: Int = 15_360

    /// The number of ticks in a sixteenth note.
    public static let ticksPerSixteenth: Int = 3_840

    /// The number of ticks in a sixty-fourth note, below which two strokes count as struck at one place.
    static let ticksPerSixtyFourth: Int = 960

    /// The largest number of quarter notes that a song can hold.
    public static let maximumQuarters: Int = 20_000

    /// The start of every song.
    public static let zero: Self = .init(ticks: 0)

    /// The last place that a song can reach.
    public static let maximum: Self = .init(ticks: maximumQuarters * ticksPerQuarter)

    /// The distance from the start of the song in ticks, between 0 and the maximum.
    public let ticks: Int

    /// The distance from the start of the song in sixteenth notes, for drawing.
    public var sixteenths: Double { Double(ticks) / Double(Self.ticksPerSixteenth) }

    /// The sixty-fourth note that is nearest to the place.
    var nearestSixtyFourth: Self {
        let steps: Int = ticks.nearestQuotient(dividedBy: Self.ticksPerSixtyFourth)
        return Self(ticks: steps * Self.ticksPerSixtyFourth)
    }

    /// Creates the place that lies the given number of ticks after the start, kept within the limits of a song.
    public init(ticks: Int) {
        self.ticks = ticks.clamped(to: 0...Self.maximumQuarters * Self.ticksPerQuarter)
    }

    /// Creates the place nearest to the given number of sixteenth notes, kept within the limits of a song.
    public init(sixteenths: Double) {
        let rounded: Double = (sixteenths * Double(Self.ticksPerSixteenth)).rounded()
        self.init(ticks: Int(exactly: rounded) ?? (rounded > 0 ? .max : 0))
    }

    /// Reads a place and refuses one that lies outside the limits of a song.
    public init(from decoder: any Decoder) throws {
        let container: any SingleValueDecodingContainer = try decoder.singleValueContainer()
        let stored: Int = try container.decode(Int.self)
        self.init(ticks: stored)
        guard ticks == stored else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "The position lies outside a song."
            )
        }
    }

    /// Tells whether the first place comes before the second.
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.ticks < rhs.ticks }

    /// Returns the place that lies the given number of ticks later, or earlier if the number is negative.
    public func advanced(by ticks: Int) -> Self { Self(ticks: self.ticks + ticks) }

    /// Returns the number of ticks from this place to the other.
    public func distance(to other: Self) -> Int { other.ticks - ticks }

    /// Writes the place as its number of ticks.
    public func encode(to encoder: any Encoder) throws {
        var container: any SingleValueEncodingContainer = encoder.singleValueContainer()
        try container.encode(ticks)
    }
}
