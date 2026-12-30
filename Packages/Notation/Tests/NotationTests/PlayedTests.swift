import Testing

@testable import Notation

/// Checks that hits look right that a drummer played and did not set on the grid.
@Suite
struct PlayedTests {
    /// An upright stage.
    private static let stage = Stage(width: 424, height: 496)
    /// The length of a bar in sixteenth notes.
    private static let bar: Double = 16
    /// The bars of the songs, the second one with a fill.
    private static let measures: [Measure] = TabSong([.groove([:]), .fill([:]), .groove([:])]).measures

    /// The rows of a song with loud hits on a drum.
    private static func rows(
        of drum: Drum,
        at positions: [Double],
        visibility: Visibility = .all,
        style: NotationStyle = .blocks
    ) -> [Row] {
        rows(
            of: positions.map { Stroke(position: $0, drum: drum, velocity: 100) },
            visibility: visibility,
            style: style
        )
    }

    /// The rows of a song.
    private static func rows(of strokes: [Stroke], visibility: Visibility, style: NotationStyle) -> [Row] {
        let song = NotedSong(measures: measures, fills: [bar..<bar + bar], score: Score(strokes: strokes))
        return StageLayout(song: song, visibility: visibility, stage: stage, style: style, scale: 7).rows
    }

    /// The boxes of the hits on a line, from the left to the right.
    private static func boxes(of drum: Drum, at positions: [Double], style: NotationStyle) -> [Box] {
        rows(of: drum, at: positions, style: style).flatMap { row in
            style.picture(of: row).hitBoxes(on: Lane(drum))
        }
    }

    @Test(arguments: NotationStyle.allCases, [0.04, 0.1, 0.2])
    func `[SR-15d17d/AK-sdc6] draws an early hit on a bar line in full`(
        style: NotationStyle, early: Double
    ) {
        let exact = Self.boxes(of: .kick, at: [0, Self.bar, 24], style: style).map(\.width)
        let played = Self.boxes(of: .kick, at: [0, Self.bar - early, 24], style: style).map(\.width)

        #expect(exact.count == 3)
        #expect(exact == played)
    }

    @Test
    func `[SR-15d17d/AK-sdc6] draws an early hit on a beat in full in the style with a grid`() {
        let exact = Self.boxes(of: .snare, at: [4, 12], style: .grid).map(\.width)
        let played = Self.boxes(of: .snare, at: [3.96, 12], style: .grid).map(\.width)

        #expect(exact.count == 2)
        #expect(exact == played)
    }

    @Test
    func `[SR-29f155/AK-ztsb] shows an early first hit of a fill and none of the bar after it`() {
        let hits = [Self.bar - 0.04, Self.bar + 4, Self.bar + Self.bar - 0.04]
        let shown = Self.rows(of: .snare, at: hits, visibility: .fills).flatMap(\.ownNotes)

        #expect(shown.map(\.position) == Array(hits.prefix(2)))
    }

    @Test
    func `[SR-ae8870/AK-zkb7] draws no beam to an early hit of the next beat`() {
        let beams = Self.rows(of: .snare, at: [0, 3.96], style: .score)
            .flatMap { NotationStyle.score.picture(of: $0).hits() }
            .filter { $0.tint.opacity < 1 }

        #expect(beams.isEmpty)
    }

    @Test
    func `[SR-61f6a3/AK-y2sh] parts a block before an early hit on a quarter note`() throws {
        let row = try #require(Self.rows(of: .snare, at: (0..<8).map { Double($0) + 0.9 }).first)
        let picture = NotationStyle.blocks.picture(of: row)
        let boxes = picture.hitBoxes(on: .snare)

        try #require(boxes.count == 8)
        #expect(!picture.areJoined(boxes[2], boxes[3]))
        #expect(picture.areJoined(boxes[3], boxes[4]))
    }

    @Test(arguments: NotationStyle.allCases, [0.1, 0.16, 0.25])
    func `[SR-15d17d/AK-tgy1] draws the loud hit of a flam in full`(
        style: NotationStyle, before: Double
    ) {
        let loud = Stroke(position: 4, drum: .snare, velocity: 100)
        let soft = Stroke(position: 4 - before, drum: .snare, velocity: 45)
        let boxes = [[loud], [soft, loud]].map { strokes in
            Self.rows(of: strokes, visibility: .all, style: style).flatMap { row in
                style.picture(of: row).hitBoxes(on: .snare)
            }
        }

        #expect(boxes.map(\.count) == [1, 2])
        // The soft hit is lower in every style.
        #expect(boxes[1].max { $0.height < $1.height } == boxes[0].first)
    }

    @Test(arguments: NotationStyle.allCases, [Drum.kick, .snare, .highTom, .floorTom])
    func `[SR-15d17d/AK-rrvm] draws a soft hit clearly lower than a loud one`(
        style: NotationStyle, drum: Drum
    ) {
        let strokes = [
            Stroke(position: 4, drum: drum, velocity: 59), Stroke(position: 12, drum: drum, velocity: 90)
        ]
        let heights = Self.rows(of: strokes, visibility: .all, style: style).flatMap { row in
            style.picture(of: row).hitBoxes.map(\.height)
        }

        #expect(heights.count == 2)
        #expect(heights[0] <= heights[1] * 0.75)
    }

    @Test
    func `[SR-15d17d/AK-tgy1] draws the loud hit of a flam in full in the small picture`() {
        let widths = [[4, 12], [3.9, 4, 12]].map { positions in
            let score = Score(strokes: positions.map { Stroke(position: $0, drum: .snare, velocity: 100) })
            return Miniature(measures: Self.measures, score: score, fills: [])
                .hits(ofBars: 0..<1, step: 2.5, height: 80)
                .compactMap(\.bounds?.width)
        }

        #expect(widths.map(\.count) == [2, 3])
        #expect(Set(widths.joined()).count == 1)
    }

    @Test
    func `[SR-15d17d/AK-tgy1] draws a snare in full that a late kick follows in the style with a grid`() {
        let snare = Stroke(position: 4, drum: .snare, velocity: 100)
        let boxes = [4, 4.1].map { kick in
            let strokes = [snare, Stroke(position: kick, drum: .kick, velocity: 100)]
            return Self.rows(of: strokes, visibility: .all, style: .grid).flatMap { row in
                NotationStyle.grid.picture(of: row).hitBoxes(on: .snare)
            }
        }

        #expect(boxes[0].count == 1)
        #expect(boxes[0] == boxes[1])
    }

    @Test
    func `[SR-61f6a3/AK-f151] joins four sixteenth notes to one block if a flam starts them`() throws {
        let row = try #require(Self.rows(of: .snare, at: [3.9, 4, 5, 6, 7]).first)
        let picture = NotationStyle.blocks.picture(of: row)
        let boxes = picture.hitBoxes(on: .snare).suffix(4)

        #expect(boxes.count == 4)
        #expect(zip(boxes, boxes.dropFirst()).allSatisfy { picture.areJoined($0, $1) })
    }

    @Test(arguments: NotationStyle.allCases, [Drum.snare, .rightCrash])
    func `[SR-4f42f3/AK-qsrx] lights a fast hit only until the next one`(
        style: NotationStyle, drum: Drum
    ) throws {
        let row = try #require(Self.rows(of: drum, at: [4, 4.5, 5], style: style).first)
        let picture = style.picture(of: row)

        #expect(!picture.soundingHits(at: 4.2).isEmpty)
        #expect(picture.soundingHits(at: 4.7).count == picture.soundingHits(at: 4.2).count)
    }

    @Test(arguments: NotationStyle.allCases)
    func `[SR-4f42f3/AK-ykyr] lights the crash and not the snare before it`(style: NotationStyle) throws {
        let strokes = [
            Stroke(position: 2, drum: .snare, velocity: 100),
            Stroke(position: 4, drum: .rightCrash, velocity: 100)
        ]
        let row = try #require(Self.rows(of: strokes, visibility: .all, style: style).first)
        let picture = style.picture(of: row)
        let snare = try #require(picture.hitBoxes(on: .snare).first)
        let lights = picture.soundingHits(at: 4).compactMap(\.bounds)

        #expect(!lights.isEmpty)
        #expect(lights.allSatisfy { $0.y + $0.height < snare.y })
    }

    @Test(arguments: NotationStyle.allCases)
    func `[SR-4f42f3/AK-h53c] lights a hit for a sixteenth note at most`(style: NotationStyle) throws {
        let row = try #require(Self.rows(of: .snare, at: [4], style: style).first)
        let picture = style.picture(of: row)

        #expect(!picture.soundingHits(at: 4).isEmpty)
        #expect(picture.soundingHits(at: 5 + Timing.tolerance).isEmpty)
    }

    @Test(arguments: NotationStyle.allCases)
    func `[SR-4f42f3/AK-h53c] lights no hit of the next row`(style: NotationStyle) throws {
        let tab = Tab.groove([.snare: "X-------X-------", .rightCrash: "X---------------"])
        let song = TabSong([tab, tab])
        let rows = song.layout(visibility: .all, stage: Self.stage, style: style, scale: 22).rows
        let next = try #require(rows.last)

        #expect(rows.count == 2)
        #expect(!style.picture(of: next).soundingHits(at: Self.bar).isEmpty)
        #expect(style.picture(of: rows[0]).soundingHits(at: Self.bar).isEmpty)
    }
}
