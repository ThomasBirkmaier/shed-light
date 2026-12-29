/// A line of a row, with the name that stands beside it.
enum Lane: String {
    case china = "China"
    case crash = "Crash"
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
    static let hanging: [Self] = [.crash, .china, .other, .ride, .hiHat]

    /// The lines that every song has, so that a drummer finds a drum at the same place from song to song.
    private static let usual: Set<Self> = [
        .crash, .china, .ride, .hiHat, .highTom, .middleTom, .lowTom, .snare, .kick
    ]

    /// The weight of a line that keeps time, and that of a line with accents; their signs are lower than those of the
    /// drums.
    private static let quietWeight: Double = 0.7
    private static let accentWeight: Double = 0.8

    /// Whether the line keeps time in the background and therefore shows small, calm marks.
    var isQuiet: Bool { self == .hiHat || self == .ride || self == .other }

    /// Whether the line shows cymbals that set accents.
    var isAccent: Bool { self == .crash || self == .china }

    /// How much of the height of a row the line gets in comparison with the others.
    var weight: Double { isQuiet ? Self.quietWeight : isAccent ? Self.accentWeight : 1 }

    /// The color of the line.
    var tint: Tint {
        switch self {
        case .china, .crash:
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

    /// The line that shows a drum.
    ///
    /// Each line has a sound of its own. Instruments that sound alike share one, and their signs tell them apart.
    init(_ drum: Drum) { // swiftlint:disable:this cyclomatic_complexity - Each drum needs its case.
        switch drum {
        case .china:
            self = .china

        case .floorTom:
            self = .floorTom

        case .hiHat, .hiHatPedal, .openHiHat:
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

        case .leftCrash, .rightCrash, .splash:
            self = .crash

        case .ride, .rideBell:
            self = .ride

        case .snare:
            self = .snare
        }
    }

    /// The lines of a song: the usual ones and those of the other drums that it plays.
    static func lines(for notes: [Note]) -> Set<Self> {
        usual.union(notes.map { Self($0.drum) })
    }
}
