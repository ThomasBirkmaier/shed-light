internal import AudioCore

/// How a kind of click sounds.
public struct ClickSound: Hashable, Sendable {
    /// The kinds of click.
    public enum Kind: CaseIterable, Hashable, Sendable {
        /// Halfway between two beats.
        case between
        /// The first beat of a bar, a beat in a cue and the first beat of a count-in.
        case first
        /// Every other beat.
        case other

        /// The same in the C interface.
        var value: sl_click_kind {
            switch self {
            case .between:
                SL_CLICK_BETWEEN

            case .first:
                SL_CLICK_FIRST

            case .other:
                SL_CLICK_OTHER
            }
        }
    }

    /// The character of a click.
    public enum Timbre: CaseIterable, Hashable, Sendable {
        /// A plain short tone.
        case beep
        /// A cowbell.
        case bell
        /// A dry stick.
        case stick
        /// A wood block.
        case wood

        /// The same in the C interface.
        var value: sl_timbre {
            switch self {
            case .beep:
                SL_TIMBRE_BEEP

            case .bell:
                SL_TIMBRE_BELL

            case .stick:
                SL_TIMBRE_STICK

            case .wood:
                SL_TIMBRE_WOOD
            }
        }
    }

    /// The character.
    public var timbre: Timbre
    /// The pitch, 100 to 8000 Hz.
    public var pitchHertz: Double
    /// 0 is silent, 1 is full level.
    public var level: Double

    /// Creates a click sound.
    public init(timbre: Timbre, pitchHertz: Double, level: Double) {
        self.timbre = timbre
        self.pitchHertz = pitchHertz
        self.level = level
    }
}
