/// What the click needs to know about a song besides its tempo.
public struct ClickGrid: Hashable, Sendable {
    /// The time signatures from which the click takes its beats.
    ///
    /// Each change starts a new bar.
    public let meterChanges: [MeterChange]

    /// The stretches in which the click announces the next section.
    public let announcements: [PositionRange]
}
