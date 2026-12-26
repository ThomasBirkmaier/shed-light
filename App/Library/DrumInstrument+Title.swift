import PracticeCore

extension DrumInstrument {
    /// The name that a drummer reads.
    var title: String {
        switch self {
        case .china:
            "China"

        case .clap:
            "Clap"

        case .crashLeft:
            "Crash left"

        case .crashRight:
            "Crash right"

        case .floorTom:
            "Floor tom"

        case .hiHatClosed:
            "Hi-hat closed"

        case .hiHatOpen:
            "Hi-hat open"

        case .hiHatPedal:
            "Hi-hat pedal"

        case .kick:
            "Kick"

        case .other:
            "Something else"

        case .ride:
            "Ride"

        case .rideBell:
            "Ride bell"

        case .sideStick:
            "Side stick"

        case .snare:
            "Snare"

        case .splash:
            "Splash"

        case .tom1:
            "Tom 1"

        case .tom2:
            "Tom 2"

        case .tom3:
            "Tom 3"
        }
    }
}
