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
}
