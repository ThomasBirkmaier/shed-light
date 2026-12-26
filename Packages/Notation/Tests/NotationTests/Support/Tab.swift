@testable import Notation

/// One bar with a line for each drum, as drummers write tabs.
///
/// `X` is a loud hit, `x` one of medium loudness, `o` a soft one and `-` a rest. The signs of a line
/// share the bar evenly, so a line with twelve of them holds triplets.
struct Tab {
    /// How hard the hits are, from 1 to 127.
    private enum Velocity: Int {
        case loud = 100
        case medium = 75
        case soft = 45
    }

    private static let quarter: Double = 4
    private static let eighth: Double = 2
    private static let quartersPerBar: Int = 4
    private static let eighthsPerBar: Int = 6

    /// The number of beats that are counted.
    let beatCount: Int
    /// The length of a beat in sixteenth notes.
    let beatLength: Double
    /// Whether the bar is marked as a fill.
    let isFill: Bool
    /// The hits of each drum.
    let lines: KeyValuePairs<Drum, String>

    /// The length of the bar in sixteenth notes.
    var length: Double { Double(beatCount) * beatLength }

    /// A bar of a groove in four quarter notes.
    static func groove(_ lines: KeyValuePairs<Drum, String>) -> Self {
        Self(beatCount: quartersPerBar, beatLength: quarter, isFill: false, lines: lines)
    }

    /// A fill in four quarter notes.
    static func fill(_ lines: KeyValuePairs<Drum, String>) -> Self {
        Self(beatCount: quartersPerBar, beatLength: quarter, isFill: true, lines: lines)
    }

    /// A fill in six eighth notes.
    static func shortFill(_ lines: KeyValuePairs<Drum, String>) -> Self {
        Self(beatCount: eighthsPerBar, beatLength: eighth, isFill: true, lines: lines)
    }

    /// How hard the hit is that a sign stands for, or nothing for a rest.
    private static func velocity(of sign: Character) -> Velocity? {
        switch sign {
        case "X":
            .loud

        case "x":
            .medium

        case "o":
            .soft

        default:
            nil
        }
    }

    /// The hits of the bar when it stands at a place in a song.
    func strokes(in measure: Measure) -> [Stroke] {
        lines.flatMap { drum, line in
            let step = (measure.end - measure.start) / Double(line.count)
            return line.enumerated().compactMap { index, sign in
                let position = measure.start + Double(index) * step
                return Self.velocity(of: sign).map { velocity in
                    Stroke(position: position, drum: drum, velocity: velocity.rawValue)
                }
            }
        }
    }
}
