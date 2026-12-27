import Testing

@testable import Notation

/// Checks the signs of the cymbals.
@Suite
struct CymbalTests {
    /// An upright stage.
    private static let stage = Stage(width: 424, height: 496)
    /// The width of a sixteenth note in points at which every sign has its usual size.
    private static let roomyScale: Double = 24
    /// Crashes in sixteenth notes on both sides, over two rows if they are narrow.
    private static let crashes = TabSong(
        Array(
            repeating: Tab.groove([.leftCrash: "X-X-X-X-X-X-X-X-", .rightCrash: "-X-X-X-X-X-X-X-X"]),
            count: 80
        )
    )

    /// Songs with accents that stand near to each other and far apart.
    private static let accents: [TabSong] = [
        crashes, TabSong(Array(repeating: .groove([.rightCrash: "----X-------X---"]), count: 80))
    ]
    /// Songs with hits that keep time.
    private static let grooves: [TabSong] = [
        TabSong(
            Array(repeating: .groove([.ride: "X-X-X-X-X-X-X-X-", .openHiHat: "XXXXXXXXXXXXXXXX"]), count: 80)
        ),
        TabSong(
            Array(repeating: .groove([.rideBell: "X-X-X-X-X-X-X-X-", .hiHat: "X-X-XXXXX-X-X-X-"]), count: 80)
        )
    ]

    /// The pictures of the rows of a song.
    private static func pictures(
        of song: TabSong,
        style: NotationStyle = .blocks,
        scale: Double = roomyScale
    ) -> [any RowPicture] {
        song.layout(visibility: .all, stage: stage, style: style, scale: scale).rows.map(style.picture)
    }

    /// The signs of a bar with some drums, from the left to the right.
    private static func signs(
        _ lines: KeyValuePairs<Drum, String>,
        style: NotationStyle = .blocks,
        scale: Double = roomyScale
    ) throws -> [Mark] {
        let picture = try #require(pictures(of: TabSong([.groove(lines)]), style: style, scale: scale).first)
        return picture.hits().filter { $0.tint == Palette.cymbals || $0.tint == Palette.quiet }
    }

    /// The course of the line of a mark, or nothing if the mark is no line.
    private static func course(of mark: Mark) -> [Point] {
        guard case .stroke(.line(let points, _), _, _) = mark else {
            return []
        }
        return points
    }

    /// The width of the line of a mark, or nothing if the mark is no line.
    private static func lineWidth(of mark: Mark) -> Double {
        guard case .stroke(_, _, let width) = mark else {
            return 0
        }
        return width
    }

    /// A loud hit on a crash.
    private static func crash(_ drum: Drum, at position: Double) -> Stroke {
        Stroke(position: position, drum: drum, velocity: 127)
    }

    /// The signs of the hits in a single bar.
    private static func signs(of score: Score, style: NotationStyle) throws -> [Mark] {
        let song = NotedSong(measures: TabSong([.groove([:])]).measures, fills: [], score: score)
        let layout = StageLayout(song: song, visibility: .all, stage: stage, style: style, scale: 7)
        return try #require(layout.rows.map(style.picture).first).hits().filter { $0.tint == Palette.cymbals }
    }

    /// The small picture of the hits in a single bar.
    private static func small(_ score: Score) -> [Mark] {
        Miniature(measures: TabSong([.groove([:])]).measures, score: score, fills: [])
            .hits(ofBars: 0..<1, step: 2, height: 80)
    }

    /// The boxes of the signs on each height of a song from its start, over all of its rows.
    private static func placedSigns(
        of song: TabSong,
        style: NotationStyle,
        scale: Double
    ) -> [Double: [Box]] {
        let rows = song.layout(visibility: .all, stage: stage, style: style, scale: scale).rows
        var lines: [Double: [Box]] = [:]
        for row in rows {
            let signs = style.picture(of: row).hits().filter { mark in
                mark.tint == Palette.cymbals || mark.tint == Palette.quiet
            }
            for bounds in signs.compactMap(\.bounds) {
                let left = bounds.x + row.range.lowerBound * scale
                let box = Box(x: left, y: bounds.y, width: bounds.width, height: bounds.height)
                let height = (box.y + box.height.half).rounded()
                // Both lines of a cross have the same place.
                if lines[height]?.contains(box) != true {
                    lines[height, default: []].append(box)
                }
            }
        }
        return lines.mapValues { line in line.sorted { $0.x < $1.x } }
    }

    /// Whether each mark ends before the next one starts.
    private static func areApart(_ boxes: [Box]) -> Bool {
        zip(boxes, boxes.dropFirst()).allSatisfy { $0.x + $0.width < $1.x }
    }

    @Test
    func `[SR-7e6722/AK-k5zz] shows the side of a crash and the roof of a splash`() throws {
        let courses = try Self.signs([
            .leftCrash: "X---------------", .rightCrash: "----X-----------", .splash: "--------X-------"
        ])
        .map(Self.course)
        .sorted { ($0.first?.x ?? 0) < ($1.first?.x ?? 0) }

        try #require(courses.map(\.count) == [2, 2, 3])
        #expect(courses[0][0].y < courses[0][1].y)
        #expect(courses[1][0].y > courses[1][1].y)
        #expect(courses[2][1].y < min(courses[2][0].y, courses[2][2].y))
    }

    @Test
    func `[SR-7e6722/AK-vd3f] shows an open hi-hat as a ring of the size of the dot`() throws {
        let dot = try #require(Self.signs([.hiHat: "X---------------"]).last)
        let ring = try #require(Self.signs([.openHiHat: "X---------------"]).last)

        guard case .fill(.ellipse(let dotBox, _), _) = dot,
            case .stroke(.ellipse(let ringBox, _), _, let line) = ring
        else {
            Issue.record("The signs have other shapes.")
            return
        }
        #expect(abs(ringBox.width + line - dotBox.width) < Timing.tolerance)
        #expect(abs(ringBox.height + line - dotBox.height) < Timing.tolerance)
    }

    @Test(arguments: NotationStyle.allCases)
    func `[SR-7e6722/AK-q824] tells apart what rings on in every style`(style: NotationStyle) throws {
        let hit = "X---------------"

        #expect(try Self.signs([.hiHat: hit], style: style) != Self.signs([.openHiHat: hit], style: style))
        #expect(try Self.signs([.ride: hit], style: style) != Self.signs([.rideBell: hit], style: style))
    }

    @Test
    func `[SR-7e6722/AK-w2kv] shows both of two crashes at the same time`() throws {
        let line = "X-X-X-X-X-X-X-X-"
        let roomy = try Self.signs([.leftCrash: line, .rightCrash: line]).compactMap(\.bounds)
        let tight = try Self.signs([.leftCrash: line, .rightCrash: line], scale: 4).compactMap(\.bounds)

        #expect(Self.areApart(roomy.sorted { $0.x < $1.x }))
        #expect(tight.count == roomy.count)
        #expect(tight[0] == tight[1])
    }

    @Test(arguments: NotationStyle.allCases)
    func `[SR-7e6722/AK-j61m] draws two crashes in full that are not exactly together`(
        style: NotationStyle
    ) throws {
        let exact = Score(strokes: [Self.crash(.leftCrash, at: 4), Self.crash(.rightCrash, at: 4)])
        let played = Score(strokes: [Self.crash(.leftCrash, at: 4), Self.crash(.rightCrash, at: 4.1)])

        #expect(try Self.signs(of: exact, style: style) == Self.signs(of: played, style: style))
        #expect(Self.small(exact) == Self.small(played))
    }

    @Test(arguments: NotationStyle.allCases)
    func `[SR-7e6722/AK-z9gp] shows what rings on if two hits fall on one instrument`(
        style: NotationStyle
    ) throws {
        let hit = "X---X---X---X---"

        #expect(
            try Self.signs([.ride: hit, .rideBell: hit], style: style)
                == Self.signs([.rideBell: hit], style: style)
        )
        #expect(
            try Self.signs([.hiHat: hit, .openHiHat: hit], style: style)
                == Self.signs([.openHiHat: hit], style: style)
        )
    }

    @Test(arguments: NotationStyle.allCases, [24, 7, 3.3, 1, 0.4])
    func `[SR-767945/AK-t4hj] keeps the signs apart in every size`(style: NotationStyle, scale: Double) {
        for song in Self.accents {
            let signs = Self.placedSigns(of: song, style: style, scale: scale)

            #expect(signs.count == 1)
            #expect(signs.values.allSatisfy(Self.areApart))
        }
    }

    @Test(arguments: NotationStyle.allCases, [24, 7, 3.3])
    func `[SR-767945/AK-by1p] keeps the hits of a groove apart`(style: NotationStyle, scale: Double) {
        for song in Self.grooves {
            let signs = Self.placedSigns(of: song, style: style, scale: scale)

            #expect(signs.count == 2)
            #expect(signs.values.allSatisfy(Self.areApart))
        }
    }

    @Test
    func `[SR-767945/AK-jsjb] keeps the color of cymbals that stand close together`() throws {
        let scale = 0.2
        let song = TabSong(Array(repeating: .groove([.rightCrash: "X---X---X---X---"]), count: 8))
        let picture = try #require(Self.pictures(of: song, scale: scale).first)
        let covered = picture.hits().filter { $0.tint == Palette.cymbals }.map(Self.lineWidth).reduce(0, +)

        #expect(covered > song.noted.end * scale * 0.6)
    }

    @Test(arguments: [2.5, 1, 0.5])
    func `[SR-767945/AK-y6df] keeps the signs apart in the small picture`(step: Double) {
        let song = Self.crashes
        let boxes = Miniature(measures: song.measures, score: song.score, fills: song.fills)
            .hits(ofBars: 0..<2, step: step, height: 80)
            .compactMap(\.bounds)

        #expect(boxes.count == 32)
        #expect(Self.areApart(boxes))
    }
}
