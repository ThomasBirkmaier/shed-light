/// A sound of the drum kit.
public enum DrumInstrument: String, CaseIterable, Codable, Sendable {
    case china
    case clap
    case crashLeft
    case crashRight
    case floorTom
    case hiHatClosed
    case hiHatOpen
    case hiHatPedal
    case kick
    case other
    case ride
    case rideBell
    case sideStick
    case snare
    case splash
    case tom1
    case tom2
    case tom3

    /// The drum or the cymbal as which the app counts the instrument when it compares beats.
    public var lane: DrumLane {
        switch self {
        case .china:
            .china

        case .clap, .sideStick, .snare:
            .snare

        case .crashLeft:
            .crashLeft

        case .crashRight:
            .crashRight

        case .floorTom:
            .floorTom

        case .hiHatClosed, .hiHatOpen, .hiHatPedal:
            .hiHat

        case .kick:
            .kick

        case .other:
            .other

        case .ride, .rideBell:
            .ride

        case .splash:
            .splash

        case .tom1:
            .tom1

        case .tom2:
            .tom2

        case .tom3:
            .tom3
        }
    }
}
