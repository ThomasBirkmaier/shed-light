/// The signs on the lines that keep time, in the styles whose marks stand around the time of a hit.
///
/// No sign is wider than the way to the next one on its line, as with the accent cymbals.
struct QuietSigns {
    /// The measures of the signs, in points unless a comment says otherwise.
    private enum Metrics {
        /// The height of a sign.
        static let sizes: ClosedRange<Double> = 8...12
        /// The part of the way to the next sign that a sign covers at most.
        static let wayShare: Double = 0.8
        /// The smallest height as a share of the usual one, for a sign that has to be narrow.
        static let lowestShare: Double = 0.5
        /// The width of the lines of a cross, and at most as a share of its width.
        static let crossLine: Double = 2.4
        static let crossShare: Double = 0.36
        /// How much of the growth of a cross goes to the width of its lines.
        static let lineGrowth: Double = 1.6
    }

    /// The places of the row.
    let geometry: RowGeometry

    /// Half of the usual height of a sign.
    func reach(on lane: Lane) -> Double {
        geometry.markHeight(of: lane).clamped(to: Metrics.sizes).half
    }

    /// The sign that names what is hit.
    ///
    /// - Parameters:
    ///   - note: The hit.
    ///   - share: The size as a share of the usual one.
    ///   - growth: How far the sign reaches beyond its usual edge in points.
    ///   - tint: The color.
    /// - Returns: The steps that draw the sign.
    func sign(of note: Note, share: Double, growth: Double, tint: Tint) -> [Mark] {
        let reach = reach(on: Lane(note.drum)) * share
        let half = min(reach, room(of: note).half)
        let size = Point(x: half + growth, y: height(for: half, reach: reach) + growth)
        return QuietSign(drum: note.drum, around: center(of: note), reach: size).marks(tint: tint)
    }

    /// The cross that does not name what is hit.
    ///
    /// - Parameters:
    ///   - note: The hit.
    ///   - share: The size as a share of the usual one.
    ///   - growth: How much larger the cross is in points.
    ///   - tint: The color.
    /// - Returns: The steps that draw the cross.
    func cross(of note: Note, share: Double, growth: Double, tint: Tint) -> [Mark] {
        let reach = reach(on: Lane(note.drum)) * share
        let room = room(of: note)
        let line = min(Metrics.crossLine, room * Metrics.crossShare)
        let half = min(reach, (room - line).half)
        let height = height(for: half, reach: reach)
        let center = center(of: note)
        return [height, -height].map { rise in
            let course = [
                Point(x: center.x - half, y: center.y - rise),
                Point(x: center.x + half, y: center.y + rise)
            ]
            return .stroke(.line(course, isClosed: false), tint, width: line + growth * Metrics.lineGrowth)
        }
    }

    /// Half of the height of a sign with half of its width: a narrow one gets smaller as a whole, but not too low.
    private func height(for half: Double, reach: Double) -> Double {
        min(reach, max(half, reach * Metrics.lowestShare))
    }

    /// The width that a sign can cover.
    private func room(of note: Note) -> Double {
        note.moment.way * geometry.row.scale * Metrics.wayShare
    }

    /// The middle of a sign.
    private func center(of note: Note) -> Point {
        Point(x: geometry.x(of: note.position), y: geometry.center(of: Lane(note.drum)))
    }
}
