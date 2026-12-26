import PracticeCore

/// One bar of the demo song, written like a tab: a letter for each sixteenth note.
///
/// `X` is a loud stroke, `x` a normal one, `o` a soft one, and `-` a rest. A longer line divides the bar finer.
struct DemoBar {
    /// The microseconds of a quarter note in most of the song: 112 beats per minute.
    static let calmTempo: Int = 535_714
    /// The microseconds of a quarter note in the loud part: 126 beats per minute.
    static let stormTempo: Int = 476_190
    /// The length of a bar in ticks.
    static let length: Int = TimeSignature.standard.ticksPerBar

    /// The velocity of an accent.
    private static let loudVelocity: UInt8 = 118
    /// The velocity of a stroke without a sign of its own.
    private static let normalVelocity: UInt8 = 100
    /// The velocity of a stroke that only fills the groove.
    private static let softVelocity: UInt8 = 45

    static let rideStart: Self = .init([
        .crashLeft: "X---------------", .ride: "----x---x---x---",
        .snare: "----X-------X---", .kick: "X-----x-x-------"
    ])
    static let ride: Self = .init([
        .ride: "x---x---x---x---", .snare: "----X--o----X---", .kick: "X-----x-x-------"
    ])
    static let crashStart: Self = .init([
        .crashLeft: "X---------------", .hiHatClosed: "--x-x-x-x-x-x-x-",
        .snare: "----X-------X---", .kick: "X-----x---x-----"
    ])
    static let verse: Self = .init([
        .hiHatClosed: "x-x-x-x-x-x-x-x-", .snare: "----X--o-o--X---", .kick: "X-----x---x-----"
    ])
    static let verseTurn: Self = .init([
        .hiHatClosed: "x-x-x-x-x-x-x---", .hiHatOpen: "--------------x-",
        .snare: "----X--o-o--X--o", .kick: "X-----x---x-x---"
    ])
    static let chorus: Self = .init([
        .crashRight: "X---X---X---X---", .snare: "----X-------X---", .kick: "X-x---x-X-x---x-"
    ])
    static let chorusTurn: Self = .init([
        .crashRight: "X---X---X---X---", .splash: "--------------X-",
        .snare: "----X-------X---", .kick: "X-x---x-X-x-x---"
    ])
    static let quiet: Self = .init([
        .hiHatPedal: "----x-------x---", .sideStick: "--------x-------", .kick: "x---------x-----"
    ])
    static let count: Self = .init(
        [.crashLeft: "X---------------", .kick: "X---------------"],
        timeSignature: TimeSignature(beats: 1, noteValue: TimeSignature.standard.noteValue)
    )
    static let storm: Self = .init(
        [
            .ride: "x-x-x-x-x-x-x-x-", .snare: "-x-x-x-x-x-x-x-x", .kick: "xxxxxxxxxxxxxxxx"
        ],
        timeSignature: .standard
    )
    static let stormTurn: Self = .init([
        .china: "X---X---X---X---", .snare: "----X-------X---", .kick: "xxxxxxxxxxxxxxxx"
    ])
    static let tomFill: Self = .init([
        .snare: "xxxx------------", .tom1: "----xxxx--------", .tom2: "--------xxxx----",
        .floorTom: "------------xxxx"
    ])
    static let snareFill: Self = .init([
        .crashRight: "X---X-----------", .snare: "----X---xxxxxxxX", .kick: "X-x---x-X---X---"
    ])
    static let roundFill: Self = .init([
        .snare: "xx-x--xx--------", .tom1: "--x-----xx------", .tom2: "----xx----xx----",
        .floorTom: "------------xxxX", .kick: "X-------X-------"
    ])
    static let longFill: Self = .init([
        .snare: "X--X--X-xxxx----", .tom1: "-xx-------------", .tom2: "----xx----------",
        .floorTom: "------------xxxx", .kick: "X-------X-------"
    ])
    static let fastFill: Self = .init([
        .snare: "xxxxxxxx----------------xxxxxxxx", .tom1: "--------xxxxxxxx----------------",
        .floorTom: "----------------xxxxxxxx--------", .kick: "X-------X-------"
    ])
    static let ending: Self = .init([
        .crashLeft: "X---------------", .crashRight: "X---------------", .kick: "X---------------"
    ])

    /// The lines of the bar.
    private let lines: [DrumInstrument: String]
    /// The time signature that starts with the bar, or nothing if the last one still holds.
    let timeSignature: TimeSignature?

    /// Writes a bar.
    private init(_ lines: [DrumInstrument: String], timeSignature: TimeSignature? = nil) {
        self.lines = lines
        self.timeSignature = timeSignature
    }

    /// The velocity of a letter, or nothing for a rest.
    private static func velocity(of letter: Character) -> UInt8? {
        switch letter {
        case "X":
            loudVelocity

        case "x":
            normalVelocity

        case "o":
            softVelocity

        default:
            nil
        }
    }

    /// Returns the strokes of the bar in a song.
    func notes(from start: Position) -> [DrumNote] {
        lines.flatMap { instrument, line in
            line.enumerated().compactMap { index, letter in
                Self.velocity(of: letter).map { velocity in
                    DrumNote(
                        position: start.advanced(by: index * Self.length / line.count),
                        instrument: instrument,
                        velocity: velocity
                    )
                }
            }
        }
    }
}
