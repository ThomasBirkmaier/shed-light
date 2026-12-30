import Testing

@testable import Notation

/// Checks what a drummer reads from a row in the style with blocks.
@Suite
struct BlocksTests {
    /// A stage on which the rows have their usual size.
    private static let stage = Stage(width: 412, height: 520)
    /// The time of a hit on the second beat, in sixteenth notes.
    private static let hitTime: Double = 4

    /// The pictures of the bars of a song, each in a row of its own.
    private static func pictures(_ tabs: Tab...) -> [any RowPicture] {
        let song = TabSong(tabs)
        // A bar fills a row of its own at this width of a sixteenth note.
        return song.layout(visibility: .all, stage: stage, style: .blocks, scale: 22).rows
            .map(NotationStyle.blocks.picture)
    }

    /// The number of thin lines that show the way of the hands in these bars.
    private static func handLines(_ tabs: [Tab]) -> Int {
        TabSong(tabs).layout(visibility: .all, stage: stage, style: .blocks, scale: 22).rows
            .flatMap { NotationStyle.blocks.picture(of: $0).hits() }
            .count { $0.tint == Palette.snare.opacity(0.42) }
    }

    @Test("[SR-21fe4d/AK-p03b] stacks the drums from the kick up to the cymbals")
    func order() throws {
        let picture = try #require(
            Self.pictures(
                .groove([
                    .splash: "---------------X",
                    .rightCrash: "--------------X-",
                    .leftCrash: "-------------X--",
                    .china: "------------X---",
                    .other: "-----------X----",
                    .rideBell: "----------X-----",
                    .ride: "---------X------",
                    .openHiHat: "--------X-------",
                    .hiHat: "-------X--------",
                    .hiHatPedal: "------X---------",
                    .highTom: "-----X----------",
                    .middleTom: "----X-----------",
                    .lowTom: "---X------------",
                    .floorTom: "--X-------------",
                    .snare: "-X--------------",
                    .kick: "X---------------"
                ])
            ).first
        )
        let middles = picture.hitBoxes.map { $0.y + $0.height.half }
        let drums = Drum.allCases.sorted { $0.rawValue < $1.rawValue }
        let steps = zip(zip(drums, drums.dropFirst()), zip(middles, middles.dropFirst()))

        #expect(middles.count == drums.count)
        for ((lower, upper), (start, end)) in steps {
            // The signs of one line have different shapes, so that their middles lie a little apart.
            #expect(Lane(lower) == Lane(upper) ? abs(start - end) < 4 : start - end > 8, "\(lower), \(upper)")
        }
    }

    @Test("[SR-3e31e1/AK-fg65] keeps the snare at one height in all rows")
    func snareHeight() {
        let tops = Self.pictures(
            .groove([.hiHat: "X-X-X-X-X-X-X-X-", .snare: "----X-------X---"]),
            .fill([.highTom: "--------XXXX----", .floorTom: "------------XXXX", .snare: "XXXX------------"])
        )
        .map { $0.hitBoxes(on: .snare).first?.y }

        #expect(tops.first != .some(nil))
        #expect(Set(tops).count == 1)
    }

    @Test("[SR-3e31e1/AK-p23r] keeps the kick at one height in all rows")
    func kickHeight() {
        let tops = Self.pictures(
            .groove([.hiHat: "X-X-X-X-X-X-X-X-", .kick: "X-------X-------"]),
            .fill([.highTom: "--------XXXX----", .floorTom: "------------XXXX", .kick: "X---X---X---X---"])
        )
        .map { $0.hitBoxes(on: .kick).first?.y }

        #expect(tops.first != .some(nil))
        #expect(Set(tops).count == 1)
    }

    @Test("[SR-61f6a3/AK-f151] joins four sixteenth notes to one block")
    func block() throws {
        let picture = try #require(Self.pictures(.fill([.snare: "XXXX------------"])).first)
        let boxes = picture.hitBoxes(on: .snare)

        #expect(boxes.count == "XXXX".count)
        #expect(zip(boxes, boxes.dropFirst()).allSatisfy { picture.areJoined($0, $1) })
    }

    @Test("[SR-61f6a3/AK-y2sh] parts a block at every quarter note")
    func pulse() throws {
        let picture = try #require(Self.pictures(.fill([.snare: "XXXXXXXX--------"])).first)
        let boxes = picture.hitBoxes(on: .snare)
        let first = boxes.prefix("XXXX".count)
        let second = boxes.dropFirst(first.count)

        #expect(first.count == second.count)
        #expect(!picture.areJoined(try #require(first.last), try #require(second.first)))
        #expect(zip(second, second.dropFirst()).allSatisfy { picture.areJoined($0, $1) })
    }

    @Test("[SR-61f6a3/AK-r36j] parts a block at every quarter note in a bar of half notes")
    func halfNotes() throws {
        let hits: KeyValuePairs<Drum, String> = [.snare: "XXXXXXXXXXXXXXXX"]
        let halves = Tab(beatCount: 2, beatLength: 8, isFill: false, lines: hits)

        let picture = try #require(Self.pictures(halves).first)
        let quarters = try #require(Self.pictures(.groove(hits)).first)

        #expect(picture.hitBoxes.count == 16)
        #expect(picture.hits() == quarters.hits())
    }

    @Test("[SR-61f6a3/AK-bdz5] keeps the groups of a bar in eighth notes that is cut short")
    func shortBar() throws {
        let bar = Measure(start: 0, end: 8, beatLength: 2, number: 1, beatsPerBar: 6)
        let score = Score(strokes: (0..<8).map { Stroke(position: Double($0), drum: .snare, velocity: 100) })
        let song = NotedSong(measures: [bar], fills: [], score: score)
        let layout = StageLayout(song: song, visibility: .all, stage: Self.stage, style: .blocks, scale: 22)
        let picture = NotationStyle.blocks.picture(of: try #require(layout.rows.first))
        let boxes = picture.hitBoxes(on: .snare)

        let joints = zip(boxes, boxes.dropFirst()).map { picture.areJoined($0, $1) }

        #expect(joints == [true, true, true, true, true, false, true])
    }

    @Test("[SR-61f6a3/AK-qg3z] joins a triplet of eighth notes to one block")
    func triplet() throws {
        let picture = try #require(Self.pictures(.fill([.lowTom: "XXX---------"])).first)
        let boxes = picture.hitBoxes(on: .lowTom)

        #expect(boxes.count == "XXX".count)
        #expect(zip(boxes, boxes.dropFirst()).allSatisfy { picture.areJoined($0, $1) })
    }

    @Test("[SR-61f6a3/AK-prhj] keeps eighth notes apart")
    func eighths() throws {
        let picture = try #require(Self.pictures(.fill([.snare: "X-X-X-X---------"])).first)
        let boxes = picture.hitBoxes(on: .snare)

        #expect(boxes.count == "XXXX".count)
        #expect(zip(boxes, boxes.dropFirst()).allSatisfy { !picture.areJoined($0, $1) })
    }

    @Test("[SR-15d17d/AK-rrvm] draws a soft hit flat")
    func loudness() throws {
        let picture = try #require(Self.pictures(.groove([.snare: "o-------X-------"])).first)
        let heights = picture.hitBoxes(on: .snare).map(\.height)

        #expect(try #require(heights.first) <= #require(heights.last).half)
    }

    @Test("[SR-4f42f3/AK-pcpm] covers a hit with the brightest color while it sounds")
    func sound() throws {
        let picture = try #require(Self.pictures(.groove([.snare: "----X-----------"])).first)
        let hit = try #require(picture.hitBoxes(on: .snare).first)
        let marks = picture.soundingHits(at: Self.hitTime)
        let light = try #require(marks.first?.bounds)

        #expect(marks.map(\.tint) == [Palette.hit])
        #expect(light.x <= hit.x)
        #expect(light.x + light.width >= hit.x + hit.width)
        #expect(light.y <= hit.y)
        #expect(light.y + light.height >= hit.y + hit.height)
    }

    @Test("[SR-61f6a3/AK-t46v] parts the blocks after two, four and six of seven eighth notes")
    func oddBar() throws {
        let bar = Tab(beatCount: 7, beatLength: 2, isFill: false, lines: [.snare: "XXXXXXXXXXXXXX"])
        let picture = try #require(Self.pictures(bar).first)
        let boxes = picture.hitBoxes(on: .snare)
        let joints = zip(boxes, boxes.dropFirst()).map { picture.areJoined($0, $1) }

        #expect(boxes.count == 14)
        #expect(joints.indices.filter { !joints[$0] } == [3, 7, 11])
    }

    @Test(arguments: [3.2, 7, 17])
    func `[SR-61f6a3/AK-k259] gives only a chain of more than eight kicks a calmer color`(scale: Double) {
        let bars = TabSong(Array(repeating: .groove([:]), count: 6)).measures
        let counts = [8, 9].map { count in
            let kicks = (0..<count).map { index in
                Stroke(position: 44 + Double(index) * 4 / 3, drum: .kick, velocity: 100)
            }
            let song = NotedSong(measures: bars, fills: [], score: Score(strokes: kicks))
            let layout = StageLayout(
                song: song, visibility: .all, stage: Self.stage, style: .blocks, scale: scale
            )
            let hits = layout.rows.flatMap { NotationStyle.blocks.picture(of: $0).hits() }
            return [Lane.kick.tint, Palette.carpet].map { tint in hits.count { $0.tint == tint } }
        }

        #expect(counts[0][0] >= 8 && counts[0][1] == 0)
        #expect(counts[1][0] == 0 && counts[1][1] >= 9)
    }

    @Test
    func `[SR-61f6a3/AK-k259] gives each kick of a long triplet the same color in every row`() {
        let kicks = (0..<36).map { Stroke(position: 44 + Double($0) * 4 / 3, drum: .kick, velocity: 100) }
        let song = NotedSong(
            measures: TabSong(Array(repeating: .groove([:]), count: 6)).measures,
            fills: [],
            score: Score(strokes: kicks)
        )
        // At this scale, the first three kicks stand at the end of a row.
        let rows = StageLayout(song: song, visibility: .all, stage: Self.stage, style: .blocks, scale: 7).rows
        let pictures = rows.map(NotationStyle.blocks.picture)

        #expect(rows.map(\.ownNotes.count) == [3, 33])
        #expect(pictures.allSatisfy { $0.hitBoxes(on: .kick).isEmpty })
    }

    @Test("[SR-f71d30/AK-v3wp] draws one line from the snare to the high tom, also over the end of a row")
    func way() {
        let inBar = [Tab.fill([.snare: "X---------------", .highTom: "-X--------------"])]
        let overRow = [Tab.fill([.snare: "---------------X"]), .fill([.highTom: "X---------------"])]

        #expect(Self.handLines(inBar) == 1)
        #expect(Self.handLines(overRow) == 1)
    }

    @Test("[SR-f71d30/AK-n7rb] draws no line while the hands rest")
    func rest() {
        #expect(Self.handLines([.fill([.snare: "X---------------", .highTom: "----X-----------"])]) == 0)
    }

    @Test("[SR-f71d30/AK-p02v] draws no line where a cymbal sounds", arguments: [Drum.leftCrash, .openHiHat])
    func cymbal(cymbal: Drum) {
        let next = "-X--------------"

        #expect(Self.handLines([.fill([.snare: "X---------------", .highTom: next, cymbal: next])]) == 0)
    }
}
