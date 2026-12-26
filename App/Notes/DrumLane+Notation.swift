import Notation
import PracticeCore

extension DrumLane {
    /// The drum that the pictures of the notes know for the lane.
    var drum: Drum {
        switch self {
        case .china:
            .china

        case .crashLeft:
            .leftCrash

        case .crashRight:
            .rightCrash

        case .floorTom:
            .floorTom

        case .hiHat:
            .hiHat

        case .kick:
            .kick

        case .other:
            .other

        case .ride:
            .ride

        case .snare:
            .snare

        case .splash:
            .splash

        case .tom1:
            .highTom

        case .tom2:
            .middleTom

        case .tom3:
            .lowTom
        }
    }
}
