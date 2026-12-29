import PracticeCore

/// A finger that changes the tempo from stop to stop.
struct TempoDrag {
    /// How far a finger moves at least from one stop to the next, in points.
    private static let leastDistance: Double = 12
    /// The usual distance of two stops in beats per minute.
    private static let stopLength: Double = 5

    /// The tempo that the finger chose last, or the one from which it started.
    private var tempo: Int
    /// The tempos at which the finger stops, with the one from which it started, so that it finds back to it.
    private let stops: [Int]
    /// The index of the tempo from which the finger started.
    private let start: Int
    /// The way of the finger at which it has the tempo of the start, in points.
    private let startWay: Double
    /// How far a finger moves from one stop to the next: as far as they are apart on the bar, but never too little.
    private let distance: Double
    /// The number of stops that the finger went, also beyond the last one.
    private var steps: Int = 0
    /// The width of the bar for the tempo in points.
    private let width: Double

    /// Starts to follow a finger.
    ///
    /// - Parameters:
    ///   - session: The state of practicing with the tempo from which the finger starts.
    ///   - width: The width of the bar for the tempo in points.
    init(in session: PracticeSession, onBarOfWidth width: Double) {
        self.init(in: session, onBarOfWidth: width, at: 0)
    }

    /// Starts to follow a finger that has already moved by some points.
    private init(in session: PracticeSession, onBarOfWidth width: Double, at way: Double) {
        let supported: ClosedRange<Int> = session.supportedBeatsPerMinute
        let length: Int = max(1, supported.upperBound - supported.lowerBound)
        let slower: [Int] = session.tempoStops.filter { stop in stop < session.beatsPerMinute }
        let faster: [Int] = session.tempoStops.filter { stop in stop > session.beatsPerMinute }
        tempo = session.beatsPerMinute
        self.width = width
        stops = slower + [session.beatsPerMinute] + faster
        start = slower.count
        startWay = way
        distance = max(Self.leastDistance, width / Double(length) * Self.stopLength)
    }

    /// Moves the finger along the bar: to the right is faster.
    ///
    /// The song can come to a place with another original tempo below the finger, or a pedal can change the tempo. Then
    /// the finger goes on from the tempo there, so that it changes nothing as long as it rests.
    ///
    /// - Parameters:
    ///   - way: The way of the finger since it came down, in points.
    ///   - session: The present state of practicing.
    /// - Returns: The tempo that the finger chooses now, or nothing if it chooses no other one than before.
    mutating func move(to way: Double, in session: PracticeSession) -> Int? {
        if session.beatsPerMinute != tempo {
            self = Self(in: session, onBarOfWidth: width, at: startWay + Double(steps) * distance)
        }
        steps = Int(((way - startWay) / distance).rounded())
        let next: Int = stops[min(max(start + steps, 0), stops.count - 1)]
        guard next != tempo else {
            return nil
        }
        tempo = next
        return next
    }
}
