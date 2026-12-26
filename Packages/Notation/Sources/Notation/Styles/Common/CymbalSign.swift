/// The sign of an accent cymbal: a line that hangs the way the cymbal does on the set.
struct CymbalSign {
    /// The accent cymbals in the order in which they hang on the set.
    private static let fromLeftToRight: [Drum] = [.leftCrash, .splash, .china, .rightCrash]
    /// The width of a sign as a share of its height.
    static let widthShare: Double = 1.3
    /// The size of each of two cymbals that are hit together, as a share of the usual one.
    private static let pairShare: Double = 0.82
    /// The space between two cymbals that are hit together in points.
    private static let pairSpace: Double = 3
    /// The thinnest line of a sign in points.
    private static let thinnestLine: Double = 4.5
    /// The width of the line as a share of the height of the sign.
    private static let lineShare: Double = 0.3
    /// The width of a splash, which is smaller than the other cymbals, as a share of theirs.
    private static let splashShare: Double = 0.6
    /// How far the top of a splash rises, as a share of the way up.
    private static let splashRise: Double = 0.6

    /// The cymbal.
    let drum: Drum
    /// The left edge of the sign.
    let left: Double
    /// The middle of the sign, from the top of the row.
    let center: Double
    /// The height of the sign.
    let height: Double
    /// The width of all signs of the cymbals that are hit together.
    let groupWidth: Double

    /// The width of the line in points.
    private var lineWidth: Double { max(Self.thinnestLine, height * Self.lineShare) }

    /// The course of the line.
    private var points: [Point] {
        let start = left + lineWidth.half
        let width = height * Self.widthShare - lineWidth
        let rise = (height - lineWidth).half
        let top = center - rise
        let bottom = center + rise
        switch drum {
        case .leftCrash:
            return [Point(x: start, y: top), Point(x: start + width, y: bottom)]

        case .splash:
            let half = (height * Self.widthShare * Self.splashShare).half
            let peak = center - rise * Self.splashRise
            return [
                Point(x: start, y: bottom),
                Point(x: start + half, y: peak),
                Point(x: start + half + half, y: bottom)
            ]

        case .china:
            return [
                Point(x: start, y: top),
                Point(x: start + width.half, y: bottom),
                Point(x: start + width, y: top)
            ]

        default:
            return [Point(x: start, y: bottom), Point(x: start + width, y: top)]
        }
    }

    /// Finds the sign of a hit at the left edge of the row.
    ///
    /// Cymbals that are hit together stand side by side in their order on the set, a little smaller.
    ///
    /// - Parameters:
    ///   - note: The hit.
    ///   - others: The hits of the row.
    ///   - height: The height of a cymbal that is hit alone.
    ///   - center: The middle of the sign, from the top of the row.
    init(_ note: Note, among others: [Note], height: Double, center: Double) {
        let partners = others.filter { $0.position.isTogether(with: note.position) }.map(\.drum)
        let group = Self.fromLeftToRight.filter(partners.contains)
        let size = height * (group.count > 1 ? Self.pairShare : 1)
        let distance = size * Self.widthShare + Self.pairSpace
        self.init(
            drum: note.drum,
            left: Double(group.firstIndex(of: note.drum) ?? 0) * distance,
            center: center,
            height: size,
            groupWidth: Double(max(1, group.count)) * distance - Self.pairSpace
        )
    }

    /// Describes a sign.
    private init(drum: Drum, left: Double, center: Double, height: Double, groupWidth: Double) {
        self.drum = drum
        self.left = left
        self.center = center
        self.height = height
        self.groupWidth = groupWidth
    }

    /// Draws a sign for a picture of the whole song, which can be narrower than usual.
    ///
    /// - Parameters:
    ///   - drum: The cymbal.
    ///   - box: The place of the sign.
    ///   - tint: The color.
    /// - Returns: The line of the sign.
    static func miniature(of drum: Drum, in box: Box, tint: Tint) -> Mark {
        // In this size, the line of the sign is just as wide as its height asks for.
        let size = thinnestLine / lineShare
        let sign = Self(drum: drum, left: 0, center: size.half, height: size, groupWidth: 0)
        let stretch = Point(x: box.width / (size * widthShare), y: box.height / size)
        let course = sign.points.map { point in
            Point(x: box.x + point.x * stretch.x, y: box.y + point.y * stretch.y)
        }
        let thickness = thinnestLine * (stretch.x + stretch.y).half
        return .stroke(.line(course, isClosed: false), tint, width: thickness)
    }

    /// The same sign, further to the right.
    func moved(by distance: Double) -> Self {
        Self(drum: drum, left: left + distance, center: center, height: height, groupWidth: groupWidth)
    }

    /// Draws the sign.
    ///
    /// - Parameters:
    ///   - tint: The color.
    ///   - growth: How far the sign reaches beyond its usual edge in points.
    /// - Returns: The line of the sign.
    func mark(tint: Tint, growth: Double) -> Mark {
        .stroke(.line(points, isClosed: false), tint, width: lineWidth + growth + growth)
    }
}
