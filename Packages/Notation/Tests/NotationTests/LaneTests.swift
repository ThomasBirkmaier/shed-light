import Testing

@testable import Notation

/// Checks which lines a song has and where they stand on a stage.
@Suite
struct LaneTests {
    /// The names of the usual lines from the bottom to the top.
    private static let usualNames: [String] = [
        "Kick", "Snare", "Tom 3", "Tom 2", "Tom 1", "Hi-Hat", "Ride", "China", "Crash"
    ]
    /// The room for the notes on the largest iPhone, upright and on its side.
    private static let upright = Stage(width: 424, height: 496)
    private static let wide = Stage(width: 880, height: 288)

    /// A song with the fewest drums that a groove needs.
    private static let few = TabSong([.groove([.snare: "----X-------X---", .kick: "X-------X-------"])])
    /// A song that plays other ones of the usual drums.
    private static let others = TabSong([
        .groove([
            .leftCrash: "X---------------",
            .china: "--X-------------",
            .rideBell: "----X-----------",
            .openHiHat: "------X---------",
            .highTom: "--------X-------",
            .middleTom: "----------X-----",
            .lowTom: "------------X---",
            .kick: "--------------X-"
        ])
    ])
    /// A song with a drum that only some songs play.
    private static let withFloorTom = TabSong([
        .groove([.floorTom: "X-X-X-X-X-X-X-X-", .snare: "----X-------X---", .kick: "X-------X-------"])
    ])

    /// The first row of a song.
    private static func row(of song: TabSong, on stage: Stage, style: NotationStyle = .blocks) throws -> Row {
        try #require(song.layout(visibility: .all, stage: stage, style: style, scale: 22).rows.first)
    }

    /// The names beside a row, from the bottom to the top.
    private static func names(of row: Row, style: NotationStyle) -> [String] {
        style.picture(of: row).names().compactMap { mark in
            guard case .label(let label) = mark else {
                return nil
            }
            return label.text
        }
    }

    /// The middles of the marks for the snare and for the kick, and the height of such a mark.
    private static func pair(in row: Row) throws -> (distance: Double, mark: Double) {
        let picture = NotationStyle.blocks.picture(of: row)
        let snare = try #require(picture.hitBoxes(on: .snare).first)
        let kick = try #require(picture.hitBoxes(on: .kick).first)
        return (kick.y + kick.height.half - snare.y - snare.height.half, kick.height)
    }

    @Test(arguments: NotationStyle.allCases)
    func `[SR-eecbc7/AK-ds0k] names the usual drums beside a song that plays few of them`(
        style: NotationStyle
    ) throws {
        let row = try Self.row(of: Self.few, on: Self.upright, style: style)

        #expect(Self.names(of: row, style: style) == Self.usualNames)
    }

    @Test
    func `[SR-eecbc7/AK-tmgd] names another drum only beside a song that plays it`() throws {
        let row = try Self.row(of: Self.withFloorTom, on: Self.upright)
        let names = Self.names(of: row, style: .blocks)

        #expect(names.firstIndex(of: "Floor") == 2)
        #expect(names.filter { $0 != "Floor" } == Self.usualNames)
    }

    @Test(arguments: [Self.upright, Self.wide])
    func `[SR-eecbc7/AK-fxn9] keeps the kick at one height from song to song`(stage: Stage) throws {
        let songs = [Self.few, Self.others]

        let large = try songs.map { song in
            try NotationStyle.blocks.picture(of: Self.row(of: song, on: stage)).hitBoxes(on: .kick).first?.y
        }
        let small = songs.map { song in
            Miniature(measures: song.measures, score: song.score, fills: song.fills)
                .hits(ofBars: 0..<1, step: 10, height: 80)
                .filter { $0.tint == Palette.kick }
                .compactMap { $0.bounds?.y }
                .first
        }

        #expect(large.first != .some(nil))
        #expect(Set(large).count == 1)
        #expect(small.first != .some(nil))
        #expect(Set(small).count == 1)
    }

    @Test(arguments: [Self.upright, Stage(width: 351, height: 220)])
    func `[SR-5758a1/AK-r4mz] fills an upright stage whatever drums a song plays`(stage: Stage) throws {
        for song in [Self.few, Self.others, Self.withFloorTom, SampleSong.song] {
            #expect(abs(try Self.row(of: song, on: stage).height - stage.height) < Timing.tolerance)
        }
    }

    @Test
    func `[SR-5758a1/AK-wnn3] parts the drums on a high stage and keeps the size of the hits`() throws {
        let usual = try Self.pair(in: Self.row(of: Self.few, on: Self.upright))
        let high = try Self.pair(in: Self.row(of: Self.few, on: Stage(width: 424, height: 700)))

        #expect(high.mark == usual.mark)
        #expect(high.distance > usual.distance)
    }

    @Test
    func `[SR-5758a1/AK-rvyp] keeps the drums together on an iPhone on its side`() throws {
        let usual = try Self.row(of: Self.few, on: Self.wide)
        let high = try Self.row(of: Self.few, on: Stage(width: 880, height: 400))

        #expect(usual.height < Self.wide.height)
        #expect(try Self.pair(in: usual).distance == Self.pair(in: high).distance)
    }
}
