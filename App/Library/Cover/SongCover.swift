import PracticeCore

/// A song as a disc: each ring is a part of the drum kit, and once around the disc is once through the song.
///
/// So the drummer recognizes a song by its own shape, also a song without a picture in its files.
nonisolated struct SongCover: Equatable, Sendable {
    /// A ring, from the inside to the outside.
    enum Ring: Int, CaseIterable {
        case kick
        case snare
        case toms
        case hiHat
        case ride
        case cymbals

        /// Finds the ring for a drum, or nothing for one that belongs to none.
        init?(_ lane: DrumLane) {
            switch lane {
            case .china, .crashLeft, .crashRight, .splash:
                self = .cymbals

            case .floorTom, .tom1, .tom2, .tom3:
                self = .toms

            case .hiHat:
                self = .hiHat

            case .kick:
                self = .kick

            case .other:
                return nil

            case .ride:
                self = .ride

            case .snare:
                self = .snare
            }
        }
    }

    /// The number of steps into which the way around the disc is cut.
    static let stepCount: Int = 96
    /// The share of the steps in use that stay below full strength, so that one roll does not make the rest thin.
    private static let quietShare: Double = 0.8
    /// The number of steps that become one on a small disc.
    private static let smallStep: Int = 2

    /// How busy each step of each ring is, from 0 to 1.
    let rings: [[Double]]

    /// The same disc with fewer rings and steps, for a size in which the eye cannot tell more of them apart.
    var small: Self {
        let cymbals: ClosedRange<Int> = Ring.hiHat.rawValue...Ring.cymbals.rawValue
        let joined: [Double] = (0..<Self.stepCount).map { step in
            rings[cymbals].map { ring in ring[step] }.max() ?? 0
        }
        let kept: [[Double]] = rings[..<cymbals.lowerBound] + [joined]
        return Self(rings: kept.map { ring in Self.shrunk(ring, by: Self.smallStep) })
    }

    /// Creates a disc from its rings.
    private init(rings: [[Double]]) {
        self.rings = rings
    }

    /// Draws a song.
    init(_ song: Song) {
        let length: Double = max(1, song.end.sixteenths)
        var counts: [[Double]] = Array(
            repeating: Array(repeating: 0, count: Self.stepCount),
            count: Ring.allCases.count
        )
        for note: DrumNote in song.notes {
            guard let ring: Ring = .init(note.instrument.lane) else {
                continue
            }
            let step: Int = .init(note.position.sixteenths / length * Double(Self.stepCount))
            counts[ring.rawValue][min(max(step, 0), Self.stepCount - 1)] += 1
        }
        rings = counts.map(Self.strengths)
    }

    /// Joins the discs of several songs, one after the other on the way around, or returns nothing without a song.
    init?(joining covers: [Self]) {
        guard !covers.isEmpty else {
            return nil
        }
        rings = Ring.allCases.map { ring in
            Self.shrunk(covers.flatMap { cover in cover.rings[ring.rawValue] }, by: covers.count)
        }
    }

    /// Tells how busy each step is compared to the busy steps of the same ring.
    private static func strengths(of counts: [Double]) -> [Double] {
        let used: [Double] = counts.filter { count in count > 0 }.sorted()
        guard !used.isEmpty else {
            return counts
        }
        let full: Double = used[Int(Double(used.count - 1) * quietShare)]
        return counts.map { count in min(1, count / full) }
    }

    /// Makes one step out of a number of steps, as busy as they are on average.
    private static func shrunk(_ ring: [Double], by count: Int) -> [Double] {
        stride(from: 0, to: ring.count, by: count).map { start in
            ring[start..<start + count].reduce(0, +) / Double(count)
        }
    }
}
