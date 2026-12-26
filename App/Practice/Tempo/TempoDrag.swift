import CoreFoundation
import PracticeCore

/// A finger that changes the tempo from stop to stop.
struct TempoDrag {
    /// How far a finger moves at least from one stop to the next, in points.
    private static let leastDistance: Double = 12
    /// The usual distance of two stops in beats per minute.
    private static let stopLength: Double = 5

    /// The tempos at which the finger stops.
    private let stops: [Int]
    /// The index of the stop that is nearest to the tempo at the start.
    private let start: Int
    /// How far a finger moves from one stop to the next: as far as they are apart on the bar, but never too little.
    private let distance: Double
    /// Tells whether the finger moves up or down instead of to the side.
    private let isUpright: Bool

    /// Starts to follow a finger.
    ///
    /// - Parameters:
    ///   - session: The state of practicing with the tempo from which the finger starts.
    ///   - way: The way that the finger has made; it decides about the direction that counts.
    ///   - width: The width of the bar for the tempo in points.
    init(in session: PracticeSession, along way: CGSize, onBarOfWidth width: Double) {
        let tempo: Int = session.beatsPerMinute
        let supported: ClosedRange<Int> = session.supportedBeatsPerMinute
        let length: Int = max(1, supported.upperBound - supported.lowerBound)
        stops = session.tempoStops.isEmpty ? [tempo] : session.tempoStops
        start =
            stops.indices.min { [stops] first, second in
                abs(stops[first] - tempo) < abs(stops[second] - tempo)
            } ?? 0
        distance = max(Self.leastDistance, width / Double(length) * Self.stopLength)
        isUpright = abs(way.height) > abs(way.width)
    }

    /// Returns the tempo after the finger has made some way from its start: to the right or up is faster.
    func tempo(after way: CGSize) -> Int {
        let steps: Double = (isUpright ? -way.height : way.width) / distance
        return stops[min(max(start + Int(steps.rounded()), 0), stops.count - 1)]
    }
}
