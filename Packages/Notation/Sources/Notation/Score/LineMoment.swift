/// What is hit at one moment on one line, and how far away the line is hit before and after it.
struct LineMoment: Equatable {
    /// The longest time in sixteenth notes between two cymbals that a drummer hits together.
    ///
    /// Nobody hits two of them at exactly the same time, and nobody plays accents one after the other that fast.
    private static let accentReach: Double = 0.4
    /// The same for a line that keeps time, where a drummer can play a roll in sixty-fourth notes.
    ///
    /// A foot that closes the hi-hat just after the stick hit it plays no second hit of the groove.
    private static let quietReach: Double = 0.24

    /// The time of the first hit, in sixteenth notes from the start of the song.
    let start: Double
    /// What is hit.
    let drums: Set<Drum>
    /// The time since the moment before it, in sixteenth notes; infinite if nothing is hit before it.
    let wayBack: Double
    /// The time until the moment after it, in sixteenth notes; infinite if nothing is hit after it.
    let wayOn: Double

    /// The time to the nearest other moment in sixteenth notes.
    var way: Double { min(wayBack, wayOn) }

    /// Finds the moments of a song.
    ///
    /// - Parameter strokes: The hits in the order of their time.
    /// - Returns: The moment of each hit.
    static func moments(of strokes: [Stroke]) -> [Self] {
        var groups: [Lane: [(start: Double, drums: Set<Drum>)]] = [:]
        let places = strokes.map { stroke in
            let lane = Lane(stroke.drum)
            let count = groups[lane]?.count ?? 0
            // A copy of the line for each hit would take seconds in a long song.
            if let last = groups[lane]?.last, isTogether(last.start, stroke.position, on: lane) {
                groups[lane]?[count - 1].drums.insert(stroke.drum)
                return (lane: lane, index: count - 1)
            }
            groups[lane, default: []].append((stroke.position, [stroke.drum]))
            return (lane: lane, index: count)
        }
        return places.map { place in
            let line = groups[place.lane] ?? []
            let group = line[place.index]
            let before = place.index > 0 ? line[place.index - 1].start : -.infinity
            let after = place.index + 1 < line.count ? line[place.index + 1].start : .infinity
            return Self(
                start: group.start,
                drums: group.drums,
                wayBack: group.start - before,
                wayOn: after - group.start
            )
        }
    }

    /// Whether two times are one moment on a line.
    private static func isTogether(_ first: Double, _ second: Double, on lane: Lane) -> Bool {
        if lane.isAccent {
            return second - first < accentReach
        }
        return lane.isQuiet ? second - first < quietReach : second.isTogether(with: first)
    }
}
