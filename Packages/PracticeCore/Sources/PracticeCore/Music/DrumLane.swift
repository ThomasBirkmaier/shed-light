/// A drum or a cymbal with all of its sounds, as which the app counts them when it compares beats.
///
/// The picture of the notes has lines of its own.
public enum DrumLane: String, CaseIterable, Codable, Sendable {
    case china
    case crashLeft
    case crashRight
    case floorTom
    case hiHat
    case kick
    case other
    case ride
    case snare
    case splash
    case tom1
    case tom2
    case tom3

    /// The lanes from the lowest to the highest line: kick, snare, toms, hi-hat, ride, cymbals.
    public static let fromLowToHigh: [Self] = [
        .kick, .snare, .other, .floorTom, .tom3, .tom2, .tom1, .hiHat, .ride, .crashLeft, .splash,
        .crashRight,
        .china
    ]

    /// Tells whether the lane shows a cymbal that only accents a beat.
    public var isAccentCymbal: Bool {
        switch self {
        case .china, .crashLeft, .crashRight, .splash:
            true

        case .floorTom, .hiHat, .kick, .other, .ride, .snare, .tom1, .tom2, .tom3:
            false
        }
    }

    /// Tells whether the lane shows a tom.
    public var isTom: Bool {
        switch self {
        case .floorTom, .tom1, .tom2, .tom3:
            true

        case .china, .crashLeft, .crashRight, .hiHat, .kick, .other, .ride, .snare, .splash:
            false
        }
    }
}
