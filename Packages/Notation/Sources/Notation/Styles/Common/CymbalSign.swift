/// The sign of an accent cymbal: a thin line that hangs the way the cymbal does on the set.
struct CymbalSign {
    /// The width of a sign as a share of its height, if it has room.
    static let widthShare: Double = 1.2
    /// The width of the line as a share of the height of the sign, and at most as a share of its width.
    ///
    /// So a narrow sign stays a line and does not become a block.
    private static let lineShare: Double = 0.2
    private static let narrowLineShare: Double = 0.36
    /// The thinnest line in points that keeps the color of a sign, as long as the sign is not narrower itself.
    private static let thinnestLine: Double = 0.8
    /// How far the top of a splash, which is smaller than the other cymbals, lies above the middle, as a share of the
    /// way up.
    private static let splashRise: Double = 0.4

    /// The cymbal.
    let drum: Drum
    /// The place of the sign.
    let box: Box

    /// The width of the line in points.
    private var lineWidth: Double {
        min(
            box.height * Self.lineShare,
            max(box.width * Self.narrowLineShare, min(box.width, Self.thinnestLine))
        )
    }

    /// The course of the middle of the line.
    private var course: [Point] {
        let inset = lineWidth.half
        let left = box.x + inset
        let right = box.x + box.width - inset
        let middle = (left + right).half
        let top = box.y + inset
        let bottom = box.y + box.height - inset
        switch drum {
        case .leftCrash:
            return [Point(x: left, y: top), Point(x: right, y: bottom)]

        case .splash:
            let peak = (top + bottom).half - (bottom - top).half * Self.splashRise
            return [Point(x: left, y: bottom), Point(x: middle, y: peak), Point(x: right, y: bottom)]

        case .china:
            return [Point(x: left, y: top), Point(x: middle, y: bottom), Point(x: right, y: top)]

        default:
            return [Point(x: left, y: bottom), Point(x: right, y: top)]
        }
    }

    /// Draws the sign.
    ///
    /// - Parameters:
    ///   - tint: The color.
    ///   - growth: How far the sign reaches beyond its usual place in points.
    /// - Returns: The line of the sign.
    func mark(tint: Tint, growth: Double) -> Mark {
        .stroke(.line(course, isClosed: false), tint, width: lineWidth + growth + growth)
    }
}
