/// A line of a row, with the name that stands beside it.
enum Lane: String {
    case cymbals = "Cymbal"
    case floorTom = "Floor"
    case highTom = "Tom 1"
    case hiHat = "Hi-Hat"
    case kick = "Kick"
    case lowTom = "Tom 3"
    case middleTom = "Tom 2"
    case other = "Extra"
    case ride = "Ride"
    case snare = "Snare"

    /// Every line, from the bottom to the top.
    static let upwards: [Self] = standing + hanging.reversed()
    /// The lines that stand on the bottom of a row, from the bottom to the top.
    static let standing: [Self] = [.kick, .snare, .floorTom, .lowTom, .middleTom, .highTom]
    /// The lines that hang from the top of a row, from the top to the bottom.
    static let hanging: [Self] = [.cymbals, .other, .ride, .hiHat]

    /// The weight of a line that keeps time.
    private static let quietWeight: Double = 0.7

    /// Whether the line keeps time in the background and therefore shows small, calm marks.
    var isQuiet: Bool { self == .hiHat || self == .ride || self == .other }

    /// How much of the height of a row the line gets in comparison with the others.
    var weight: Double { isQuiet ? Self.quietWeight : 1 }

    /// The color of the line.
    var tint: Tint {
        switch self {
        case .cymbals:
            Palette.cymbals

        case .floorTom:
            Palette.floorTom

        case .hiHat, .other, .ride:
            Palette.quiet

        case .highTom:
            Palette.highTom

        case .kick:
            Palette.kick

        case .lowTom:
            Palette.lowTom

        case .middleTom:
            Palette.middleTom

        case .snare:
            Palette.snare
        }
    }

    /// The line that shows a drum; all accent cymbals share one, because their shapes tell them apart.
    init(_ drum: Drum) {
        switch drum {
        case .china, .leftCrash, .rightCrash, .splash:
            self = .cymbals

        case .floorTom:
            self = .floorTom

        case .hiHat:
            self = .hiHat

        case .highTom:
            self = .highTom

        case .kick:
            self = .kick

        case .lowTom:
            self = .lowTom

        case .middleTom:
            self = .middleTom

        case .other:
            self = .other

        case .ride:
            self = .ride

        case .snare:
            self = .snare
        }
    }
}
