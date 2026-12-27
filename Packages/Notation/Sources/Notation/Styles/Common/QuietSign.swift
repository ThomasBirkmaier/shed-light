/// The small sign of a hit on a line that keeps time.
///
/// What rings on has a sign of its own: a ring for the open hi-hat, which is as calm as the dot of the closed one, and
/// a bell for the bell of the ride.
struct QuietSign {
    /// The width of the line of a ring in points, and at most as a share of the width of the ring.
    private static let ringLine: Double = 1.6
    private static let ringShare: Double = 0.3
    /// The size of a diamond and of a bell as a share of that of a dot, which looks larger than they do.
    private static let pointedShare: Double = 1.2
    /// The space above and below the bell, as a share of its height.
    private static let bellInset: Double = 0.05

    /// The drum.
    private let drum: Drum
    /// The place of the sign.
    private let box: Box

    /// The corners of a diamond.
    private var diamond: [Point] {
        let middle = Point(x: box.x + box.width.half, y: box.y + box.height.half)
        return [
            Point(x: box.x, y: middle.y),
            Point(x: middle.x, y: box.y),
            Point(x: box.x + box.width, y: middle.y),
            Point(x: middle.x, y: box.y + box.height)
        ]
    }

    /// The corners of a bell, which is a triangle.
    private var bell: [Point] {
        let inset = box.height * Self.bellInset
        let bottom = box.y + box.height - inset
        return [
            Point(x: box.x, y: bottom),
            Point(x: box.x + box.width.half, y: box.y + inset),
            Point(x: box.x + box.width, y: bottom)
        ]
    }

    /// Places a sign where a dot would start.
    ///
    /// - Parameters:
    ///   - drum: The drum.
    ///   - dot: The place of the dot.
    init(drum: Drum, inPlaceOf dot: Box) {
        self.drum = drum
        let isPointed = drum == .ride || drum == .rideBell
        let share = isPointed ? Self.pointedShare : 1
        let height = dot.height * share
        box = Box(x: dot.x, y: dot.y + (dot.height - height).half, width: dot.width * share, height: height)
    }

    /// Places a sign around a point.
    ///
    /// - Parameters:
    ///   - drum: The drum.
    ///   - center: The middle of the sign.
    ///   - reach: How far the sign reaches to the side and up from there.
    init(drum: Drum, around center: Point, reach: Point) {
        self.drum = drum
        box = Box(
            x: center.x - reach.x,
            y: center.y - reach.y,
            width: reach.x + reach.x,
            height: reach.y + reach.y
        )
    }

    /// Draws the sign.
    ///
    /// - Parameter tint: The color.
    /// - Returns: The steps that draw the sign; the lines behind it do not run through a ring.
    func marks(tint: Tint) -> [Mark] {
        switch drum {
        case .openHiHat:
            let line = min(Self.ringLine, box.width * Self.ringShare)
            let ring = Box(
                x: box.x + line.half,
                y: box.y + line.half,
                width: box.width - line,
                height: box.height - line
            )
            return [.fill(.ellipse(ring), Palette.stage), .stroke(.ellipse(ring), tint, width: line)]

        case .ride:
            return [.fill(.line(diamond, isClosed: true), tint)]

        case .rideBell:
            return [.fill(.line(bell, isClosed: true), tint)]

        default:
            return [.fill(.ellipse(box), tint)]
        }
    }
}
