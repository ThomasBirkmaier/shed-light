/// The marks of the hits in the style with the path of the hands.
struct HandPathMarks {
    /// The measures of the marks, in points unless a comment says otherwise.
    private enum Metrics {
        /// The height of a round mark as a share of the height of its line.
        static let headShare: Double = 0.62
        static let headSizes: ClosedRange<Double> = 12...22
        /// The width of a round mark at most, as a share of the way to the next one.
        static let widthShare: Double = 0.7
        static let narrowestHead: Double = 3
        static let quietLine: Double = 2
        /// The width of a kick at most, as a share of the way to the next one.
        static let kickShare: Double = 0.45
        static let kickWidths: ClosedRange<Double> = 3...9
        static let kickRadius: Double = 3
        /// The height of the bar that joins kicks within a beat, as a share of the height of a kick.
        static let footShare: Double = 0.3
        /// The longest way in sixteenth notes between two kicks with a common bar.
        static let longestFoot: Double = 1.02
        static let crossSizes: ClosedRange<Double> = 8...12
        static let crossLine: Double = 2.4
        /// How much of the growth of a mark goes to the width of its lines.
        static let lineGrowth: Double = 1.6
        static let cymbalSizes: ClosedRange<Double> = 13...20
        /// The time in sixteenth notes after which another hit no longer matters for the width of a mark.
        static let farthest: Double = 4
    }

    /// The places of the row.
    let geometry: RowGeometry

    /// The bars that join the kicks within a beat, so that a drummer reads them as one figure of the foot.
    var feet: [Mark] {
        let kicks = geometry.row.ownNotes.filter { $0.drum == .kick }
        let height = geometry.markHeight(of: .kick) * Metrics.footShare
        let ground = geometry.center(of: .kick) + geometry.markHeight(of: .kick).half
        return zip(kicks, kicks.dropFirst()).compactMap { kick, next in
            let isNear = next.position - kick.position <= Metrics.longestFoot
            guard isNear, beat(of: kick.position) == beat(of: next.position) else {
                return nil
            }
            let start = geometry.x(of: kick.position)
            let width = geometry.x(of: next.position) - start
            let bar = Box(x: start, y: ground - height, width: width, height: height)
            return .fill(.box(bar), Palette.carpet.tint)
        }
    }

    /// The mark of a hit in the color of its drum.
    func mark(of note: Note) -> [Mark] {
        mark(of: note, growth: 0, tint: note.isCarpet ? Palette.carpet.tint : Lane(note.drum).tint)
    }

    /// The mark of a hit.
    ///
    /// - Parameters:
    ///   - note: The hit.
    ///   - growth: How far the mark reaches beyond its usual edge in points.
    ///   - tint: The color of the mark.
    /// - Returns: The steps that draw the mark.
    func mark(of note: Note, growth: Double, tint: Tint) -> [Mark] {
        let lane = Lane(note.drum)
        switch lane {
        case .kick:
            return [kick(note, growth: growth, tint: tint)]

        case .cymbals:
            return [cymbal(note, growth: growth, tint: tint)]

        case .hiHat, .other, .ride:
            return cross(note, on: lane, growth: growth, tint: tint)

        case .floorTom, .highTom, .lowTom, .middleTom, .snare:
            return head(note, on: lane, growth: growth, tint: tint)
        }
    }

    /// The time from a hit to the nearest other one of the same hands or of the same foot, in sixteenth notes.
    func way(from note: Note) -> Double {
        let others = geometry.row.notes.filter { other in
            (other.drum == note.drum || (other.drum.isSkin && note.drum.isSkin))
                && !other.position.isTogether(with: note.position)
        }
        return others.map { other in abs(other.position - note.position) }.min() ?? Metrics.farthest
    }

    /// The half width and the half height of the round mark for a hit on a drum with a skin.
    ///
    /// Hits that follow each other fast get narrower, so that each of them stays visible on its own.
    private func headReach(of note: Note, on lane: Lane) -> Point {
        let size = (geometry.height(of: lane) * Metrics.headShare).clamped(to: Metrics.headSizes)
        let room = way(from: note) * geometry.row.scale * Metrics.widthShare
        let width = max(Metrics.narrowestHead, min(size, room))
        return Point(x: width.half, y: size.half)
    }

    /// The round mark of a hit on a drum with a skin; a soft hit is a ring.
    private func head(_ note: Note, on lane: Lane, growth: Double, tint: Tint) -> [Mark] {
        let full = headReach(of: note, on: lane)
        let share = note.loudness == .loud ? 1 : Loudness.medium.heightShare
        let isRing = note.loudness == .soft
        // The line of a ring reaches to both sides of its course.
        let inset = isRing ? Metrics.quietLine.half : 0
        let reach = Point(x: full.x * share + growth - inset, y: full.y * share + growth - inset)
        let center = Point(x: geometry.x(of: note.position), y: geometry.center(of: lane))
        let box = Box(
            x: center.x - reach.x,
            y: center.y - reach.y,
            width: reach.x + reach.x,
            height: reach.y + reach.y
        )
        let outline = Outline.box(box, radius: min(reach.x, reach.y))
        guard isRing else {
            return [.fill(outline, tint)]
        }
        return [.fill(outline, Palette.stage.tint), .stroke(outline, tint, width: Metrics.quietLine)]
    }

    /// The upright mark of a kick, which stands on the ground.
    private func kick(_ note: Note, growth: Double, tint: Tint) -> Mark {
        let height = geometry.markHeight(of: .kick)
        let ground = geometry.center(of: .kick) + height.half
        let room = way(from: note) * geometry.row.scale * Metrics.kickShare
        let width = room.clamped(to: Metrics.kickWidths) + growth + growth
        let top = ground - height * note.loudness.heightShare - growth
        let left = geometry.x(of: note.position) - width.half
        let box = Box(x: left, y: top, width: width, height: ground - top)
        return .fill(.box(box, radius: min(Metrics.kickRadius, width.half)), tint)
    }

    /// The cross of a hit on a line that keeps time.
    private func cross(_ note: Note, on lane: Lane, growth: Double, tint: Tint) -> [Mark] {
        let share = note.loudness == .soft ? Loudness.medium.heightShare : 1
        let reach = geometry.markHeight(of: lane).clamped(to: Metrics.crossSizes).half * share
        let x = geometry.x(of: note.position)
        let y = geometry.center(of: lane)
        let lines = [reach, -reach].map { rise in
            [Point(x: x - reach, y: y - rise), Point(x: x + reach, y: y + rise)]
        }
        let width = Metrics.crossLine + growth * Metrics.lineGrowth
        return lines.map { line in .stroke(.line(line, isClosed: false), tint, width: width) }
    }

    /// The sign of an accent cymbal; the middle of all cymbals that are hit together stands at the time of the hit.
    private func cymbal(_ note: Note, growth: Double, tint: Tint) -> Mark {
        let height = (geometry.markHeight(of: .cymbals) + 1).clamped(to: Metrics.cymbalSizes)
        let center = geometry.center(of: .cymbals)
        let sign = CymbalSign(note, among: geometry.row.ownNotes, height: height, center: center)
        let left = geometry.x(of: note.position) - sign.groupWidth.half
        // On the first beat, two cymbals would cover the name of their line.
        return sign.moved(by: max(RowGeometry.nameWidth, left)).mark(tint: tint, growth: growth)
    }

    /// The number of the beat in which a time lies, counted from the start of the row.
    private func beat(of position: Double) -> Int? {
        geometry.row.beats.lastIndex { beat in beat.start <= position + Timing.tolerance }
    }
}
