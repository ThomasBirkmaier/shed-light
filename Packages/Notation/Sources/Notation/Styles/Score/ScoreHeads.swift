/// The heads of the hits in the style of a printed score.
struct ScoreHeads {
    /// The measures of the heads, in points unless a comment says otherwise.
    private enum Metrics {
        /// The height of a head as a share of the height of its line.
        static let heightShare: Double = 0.46
        static let heights: ClosedRange<Double> = 9...16
        /// The width of a head as a share of its height.
        static let widthShare: Double = 1.35
        /// The width of a head at most, as a share of the way to the next one.
        static let wayShare: Double = 0.8
        static let narrowest: Double = 4
        /// The angle of a head in radians.
        static let tilt: Double = -0.22
        static let ringWidth: Double = 2
        /// The time in sixteenth notes after which another hit no longer matters for the width of a head.
        static let farthest: Double = 4
    }

    /// The places of the row.
    let geometry: RowGeometry
    /// The signs of the accent cymbals.
    private let signs: CymbalSigns
    /// The signs on the lines that keep time.
    private let quietSigns: QuietSigns

    /// Prepares the heads of a row.
    init(geometry: RowGeometry) {
        self.geometry = geometry
        signs = CymbalSigns(geometry: geometry, anchor: .middle)
        quietSigns = QuietSigns(geometry: geometry)
    }

    /// The head of a hit in the color of its drum.
    func marks(of note: Note) -> [Mark] {
        marks(of: note, growth: 0, tint: Lane(note.drum).tint)
    }

    /// The head of a hit.
    ///
    /// - Parameters:
    ///   - note: The hit.
    ///   - growth: How far the head reaches beyond its usual edge in points.
    ///   - tint: The color of the head.
    /// - Returns: The steps that draw the head.
    func marks(of note: Note, growth: Double, tint: Tint) -> [Mark] {
        switch note.drum {
        case .china, .leftCrash, .rightCrash, .splash:
            [signs.sign(of: note).mark(tint: tint, growth: growth)]

        case .hiHat, .other:
            quietSigns.cross(of: note, share: 1, growth: growth, tint: tint)

        case .openHiHat, .ride, .rideBell:
            quietSigns.sign(of: note, share: 1, growth: growth, tint: tint)

        case .floorTom, .highTom, .kick, .lowTom, .middleTom, .snare:
            head(note, growth: growth, tint: tint)
        }
    }

    /// Half of the height of the head of a hit, where its stem ends.
    func reach(of note: Note) -> Double {
        let lane = Lane(note.drum)
        if lane.isAccent {
            return signs.height(on: lane).half
        }
        if lane.isQuiet {
            return quietSigns.reach(on: lane)
        }
        return (geometry.height(of: lane) * Metrics.heightShare).clamped(to: Metrics.heights).half
    }

    /// The middle of the head of a hit.
    private func center(of note: Note) -> Point {
        Point(x: geometry.x(of: note.position), y: geometry.center(of: Lane(note.drum)))
    }

    /// The round head of a hit on a drum; a soft hit is a ring.
    private func head(_ note: Note, growth: Double, tint: Tint) -> [Mark] {
        let isRing = note.loudness == .soft
        let share = note.loudness == .loud ? 1 : Loudness.medium.heightShare
        let others = geometry.row.notes.filter { other in
            (other.drum == .kick) == (note.drum == .kick) && (other.drum == .kick || other.drum.isSkin)
                && !other.position.isTogether(with: note.position)
        }
        let way = others.map { other in abs(other.position - note.position) }.min() ?? Metrics.farthest
        let room = max(Metrics.narrowest, way * geometry.row.scale * Metrics.wayShare).half
        let width = min(reach(of: note) * share * Metrics.widthShare, room)
        // A head that has to be narrow gets smaller as a whole, so that it stays round.
        let height = min(reach(of: note) * share, width * Metrics.widthShare)
        let inset = isRing ? Metrics.ringWidth.half : 0
        let center = center(of: note)
        let box = Box(
            x: center.x - width - growth + inset,
            y: center.y - height - growth + inset,
            width: (width + growth - inset) + (width + growth - inset),
            height: (height + growth - inset) + (height + growth - inset)
        )
        let outline = Outline.ellipse(box, tilt: width > height ? Metrics.tilt : 0)
        guard isRing else {
            return [.fill(outline, tint)]
        }
        return [.fill(outline, Palette.stage), .stroke(outline, tint, width: Metrics.ringWidth)]
    }
}
