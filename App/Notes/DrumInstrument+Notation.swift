import Notation
import PracticeCore

extension DrumInstrument {
    /// The drum that the pictures of the notes know for the instrument.
    var drum: Drum {
        switch self {
        case .china:
            .china

        case .clap, .sideStick, .snare:
            .snare

        case .crashLeft:
            .leftCrash

        case .crashRight:
            .rightCrash

        case .floorTom:
            .floorTom

        case .hiHatClosed:
            .hiHat

        case .hiHatOpen:
            .openHiHat

        case .hiHatPedal:
            .hiHatPedal

        case .kick:
            .kick

        case .other:
            .other

        case .ride:
            .ride

        case .rideBell:
            .rideBell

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
