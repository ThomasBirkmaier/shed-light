internal import AudioCore

/// What the click counts.
public struct ClickTrack: Hashable, Sendable {
    /// When a soft click sounds halfway between two beats.
    public enum Between: Hashable, Sendable {
        /// Always.
        case always
        /// Never.
        case off
        /// Only while the half beat lasts at least 0.33 s at the current rate.
        case whenSlow

        /// The same in the C interface.
        var value: sl_between {
            switch self {
            case .always:
                SL_BETWEEN_ALWAYS

            case .off:
                SL_BETWEEN_OFF

            case .whenSlow:
                SL_BETWEEN_WHEN_SLOW
            }
        }
    }

    /// Meters in the order of their ticks; the first stands at tick 0.
    public var meters: [Meter]
    /// Ranges, such as the beats before a new section, in which every beat sounds like the first
    /// beat of a bar.
    ///
    /// In the order of their ticks, without overlap.
    public var cues: [Range<Int>]
    /// When a click sounds between the beats.
    public var between: Between

    /// Creates a click track.
    public init(meters: [Meter], cues: [Range<Int>] = [], between: Between = .off) {
        self.meters = meters
        self.cues = cues
        self.between = between
    }
}
