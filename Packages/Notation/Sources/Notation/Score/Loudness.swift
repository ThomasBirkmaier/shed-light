/// How loud a hit is, in the steps that a picture shows.
enum Loudness {
    case loud
    case medium
    case soft

    /// The smallest velocity of a loud hit.
    private static let loudVelocity: Int = 90
    /// The smallest velocity of a hit that is not soft.
    private static let mediumVelocity: Int = 60
    /// The share of its full height that a hit of medium loudness has.
    private static let mediumShare: Double = 0.7
    /// The share of its full height that a soft hit has.
    private static let softShare: Double = 0.45

    /// The share of its full height that the mark of a hit has.
    var heightShare: Double {
        switch self {
        case .loud:
            1

        case .medium:
            Self.mediumShare

        case .soft:
            Self.softShare
        }
    }

    /// The loudness of a hit with a velocity from 1 to 127.
    init(velocity: Int) {
        if velocity >= Self.loudVelocity {
            self = .loud
        } else {
            self = velocity >= Self.mediumVelocity ? .medium : .soft
        }
    }
}
