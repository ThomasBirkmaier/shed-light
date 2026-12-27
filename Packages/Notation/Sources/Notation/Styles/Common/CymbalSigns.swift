/// The signs of the accent cymbals in a row.
///
/// No sign is wider than the way to the next one on its line, so that they stay apart while many bars stand close
/// together.
struct CymbalSigns {
    /// How a sign stands at the time of its hit.
    enum Anchor {
        /// Its left edge.
        case edge
        /// Its middle.
        case middle
    }

    /// The measures of the signs, in points unless a comment says otherwise.
    private enum Metrics {
        /// The height of a sign as a share of that of a loud mark on its line.
        static let heightShare: Double = 0.44
        static let heights: ClosedRange<Double> = 10...14
        /// The smallest height as a share of the usual one, while many bars stand close together.
        static let smallestShare: Double = 0.6
        /// The part of the way to the next sign that a sign covers at most.
        static let wayShare: Double = 0.8
        /// The space between two cymbals that are hit together, and the smallest width of each of them; without room
        /// for it, they stand on top of each other.
        static let pairSpace: Double = 2
        static let narrowestOfPair: Double = 5
    }

    /// The cymbals of a line in the order in which they hang on the set.
    private static let fromLeftToRight: [Drum] = [.leftCrash, .splash, .rightCrash]

    /// The places of the row.
    private let geometry: RowGeometry
    /// How a sign stands at the time of its hit.
    private let anchor: Anchor
    /// The accent cymbals that the row shows, by the start of their moment, and the time of the first of them; a hidden
    /// bar can hold one of a pair.
    private let shown: [Double: (start: Double, drums: Set<Drum>)]

    /// Finds the accent cymbals of a row.
    init(geometry: RowGeometry, anchor: Anchor) {
        self.geometry = geometry
        self.anchor = anchor
        shown = geometry.row.notes.reduce(into: [:]) { shown, note in
            if note.drum.isAccent {
                shown[note.moment.start, default: (note.position, [])].drums.insert(note.drum)
            }
        }
    }

    /// The height of the signs on a line.
    func height(on lane: Lane) -> Double {
        (geometry.markHeight(of: lane) * Metrics.heightShare).clamped(to: Metrics.heights)
            * max(Metrics.smallestShare, geometry.roundShare)
    }

    /// The sign of a hit.
    func sign(of note: Note) -> CymbalSign {
        let lane = Lane(note.drum)
        let partners = note.moment.drums.intersection(shown[note.moment.start]?.drums ?? [])
        let group = Self.fromLeftToRight.filter(partners.contains)
        let height = height(on: lane)
        let room = room(at: note.moment)
        let usual = min(height * CymbalSign.widthShare, room)
        let share = (room - Metrics.pairSpace * Double(group.count - 1)) / Double(max(1, group.count))
        let isPair = group.count > 1 && share >= Metrics.narrowestOfPair
        let width = isPair ? min(usual, share) : usual
        let index = isPair ? group.firstIndex(of: note.drum) ?? 0 : 0
        let count = isPair ? group.count : 1
        let distance = width + Metrics.pairSpace
        let start =
            switch anchor {
            case .edge:
                x(of: note)

            case .middle:
                // On the first beat, two cymbals would cover the name of their line.
                max(RowGeometry.nameWidth, x(of: note) - (Double(count) * distance - Metrics.pairSpace).half)
            }
        return CymbalSign(
            drum: note.drum,
            box: Box(
                x: start + Double(index) * distance,
                y: geometry.center(of: lane) - height.half,
                width: width,
                height: height
            )
        )
    }

    /// The place at which the sign of a hit stands, which is the same for all cymbals that are hit together.
    func x(of note: Note) -> Double {
        let start = shown[note.moment.start]?.start ?? note.position
        return switch anchor {
        case .edge:
            geometry.markX(of: start)

        case .middle:
            geometry.x(of: start)
        }
    }

    /// The width that all signs of a moment can cover together.
    private func room(at moment: LineMoment) -> Double {
        let way =
            switch anchor {
            case .edge:
                moment.wayOn

            case .middle:
                moment.way
            }
        return way * geometry.row.scale * Metrics.wayShare
    }
}
