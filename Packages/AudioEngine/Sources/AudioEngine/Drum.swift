internal import AudioCore

/// The sounds of the drum kit.
public enum Drum: CaseIterable, Hashable, Sendable {
    /// China cymbal.
    case china
    /// Hand clap.
    case clap
    /// Crash cymbal on the left.
    case crashLeft
    /// Crash cymbal on the right.
    case crashRight
    /// Lowest tom.
    case floorTom
    /// Hi-hat, closed.
    case hatClosed
    /// Hi-hat, open; a closed or foot stroke ends its sound.
    case hatOpen
    /// Hi-hat, closed with the foot.
    case hatPedal
    /// Bass drum.
    case kick
    /// Any other instrument: a neutral wooden sound.
    case other
    /// Ride cymbal.
    case ride
    /// Bell of the ride cymbal.
    case rideBell
    /// Stick laid across the snare.
    case sideStick
    /// Snare, hit in the middle.
    case snare
    /// Splash cymbal.
    case splash
    /// Highest tom.
    case tom1
    /// Second tom.
    case tom2
    /// Third tom.
    case tom3

    /// The same in the C interface.
    var value: sl_drum {
        switch self {
        case .china:
            SL_DRUM_CHINA

        case .clap:
            SL_DRUM_CLAP

        case .crashLeft:
            SL_DRUM_CRASH_LEFT

        case .crashRight:
            SL_DRUM_CRASH_RIGHT

        case .floorTom:
            SL_DRUM_FLOOR_TOM

        case .hatClosed:
            SL_DRUM_HAT_CLOSED

        case .hatOpen:
            SL_DRUM_HAT_OPEN

        case .hatPedal:
            SL_DRUM_HAT_PEDAL

        case .kick:
            SL_DRUM_KICK

        case .other:
            SL_DRUM_OTHER

        case .ride:
            SL_DRUM_RIDE

        case .rideBell:
            SL_DRUM_RIDE_BELL

        case .sideStick:
            SL_DRUM_SIDE_STICK

        case .snare:
            SL_DRUM_SNARE

        case .splash:
            SL_DRUM_SPLASH

        case .tom1:
            SL_DRUM_TOM_1

        case .tom2:
            SL_DRUM_TOM_2

        case .tom3:
            SL_DRUM_TOM_3
        }
    }
}
