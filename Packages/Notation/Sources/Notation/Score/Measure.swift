/// One bar as a drummer counts it.
public struct Measure: Equatable, Sendable {
    /// The longest beat in sixteenth notes that a drummer counts in groups.
    private static let longestGroupedBeat: Double = 2
    /// The longest time in sixteenth notes from one pulse to the next: a quarter note.
    private static let longestPulse: Double = 4
    /// The number of short beats that form one pulse in a compound meter such as 6/8.
    private static let compoundGroup: Int = 3
    /// The number of short beats that form one pulse in every other meter.
    private static let simpleGroup: Int = 2

    /// The start of the bar, in sixteenth notes from the start of the song.
    public let start: Double
    /// The end of the bar, in sixteenth notes from the start of the song.
    public let end: Double
    /// The length of one beat in sixteenth notes, such as 4 for a quarter note.
    public let beatLength: Double
    /// The number of the bar in its section, starting at 1.
    let number: Int
    /// The number of beats that the time signature names, also if the bar is cut short.
    private let beatsPerBar: Int?
    /// What the bar shows while its hits are hidden, or nothing.
    public let caption: String?

    /// The number of beats that are counted; the last one can be cut short.
    private var beatCount: Int {
        Int(((end - start) / beatLength - Timing.tolerance).rounded(.up))
    }

    /// The time from the start to the end of the bar.
    public var range: Range<Double> { start..<end }

    /// The length of the bar in sixteenth notes.
    var length: Double { end - start }

    /// The beats of the bar in the order in which they are counted.
    var beats: [Beat] {
        (0..<beatCount).map { index in
            let place = start + Double(index) * beatLength
            return Beat(number: index + 1, start: place, length: min(beatLength, end - place), measure: self)
        }
    }

    /// The times that a drummer feels as a pulse: every quarter note, or two or three eighth notes.
    var pulses: [Double] {
        let isCompound = (beatsPerBar ?? beatCount).isMultiple(of: Self.compoundGroup)
        let group = isCompound ? Self.compoundGroup : Self.simpleGroup
        let isGrouped = beatLength <= Self.longestGroupedBeat
        return beats.filter { !isGrouped || ($0.number - 1).isMultiple(of: group) }.flatMap { beat in
            stride(from: beat.start, to: beat.end - Timing.tolerance, by: Self.longestPulse)
        }
    }

    /// Describes a bar.
    ///
    /// - Parameters:
    ///   - start: The start of the bar, in sixteenth notes from the start of the song.
    ///   - end: The end of the bar; it lies within a beat if the next bar starts too early.
    ///   - beatLength: The length of one beat in sixteenth notes, such as 4 for a quarter note.
    ///   - number: The number of the bar in its section, starting at 1.
    ///   - beatsPerBar: The number of beats that the time signature names, or nothing if the bar has all of them.
    ///   - caption: What the bar shows while its hits are hidden, or nothing.
    public init(
        start: Double,
        end: Double,
        beatLength: Double,
        number: Int,
        beatsPerBar: Int? = nil,
        caption: String? = nil
    ) {
        self.start = start
        self.end = end
        self.beatLength = beatLength
        self.beatsPerBar = beatsPerBar
        self.number = number
        self.caption = caption
    }

    /// Whether a hit belongs to the bar.
    func contains(_ position: Double) -> Bool {
        Timing.isInside(position, of: range)
    }

    /// Whether a hit falls on a pulse that a drummer feels.
    func hasPulse(at position: Double) -> Bool {
        let place = Timing.place(of: position)
        return pulses.contains { Timing.place(of: $0) == place }
    }
}
