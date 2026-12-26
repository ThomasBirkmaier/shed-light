import Testing

@testable import Notation

/// Checks which bars stand together in a row and which row the stage shows.
@Suite
struct StageLayoutTests {
    /// A stage of an iPhone on its side.
    private static let wideStage = Stage(width: 830, height: 250)
    /// A stage of an upright iPhone.
    private static let uprightStage = Stage(width: 412, height: 480)
    /// A bar with a fill.
    private static let fillBar = Tab.fill([.highTom: "--------XXXX----", .snare: "XXXX----XXXX----"])
    /// A bar without a fill.
    private static let calmBar = Tab.groove([.snare: "----X-------X---", .kick: "X-------X-------"])
    /// A song with a fill in its fourth and one in its last bar.
    private static let song = TabSong([
        calmBar, calmBar, calmBar, fillBar, calmBar, calmBar, calmBar, fillBar, fillBar
    ])

    /// A song with a fill that starts in the last bar of the first row and lasts two bars.
    private static let songWithLongFill = TabSong([calmBar, calmBar, fillBar, fillBar, calmBar, calmBar])

    /// The indices of the bars that each row of a song shows.
    private static func bars(on stage: Stage, of song: TabSong = song) -> [[Int]] {
        song.layout(of: song.range, visibility: .all, stage: stage).rows.map { row in
            song.measures.indices.filter { Timing.overlap(song.measures[$0].range, row.range) }
        }
    }

    /// The hits that the rows of the song show.
    private static func notes(visibility: Excerpt.Visibility) -> [Note] {
        song.layout(of: song.range, visibility: visibility, stage: wideStage).rows.flatMap(\.ownNotes)
    }

    @Test("[SR-d8d41f/AK-yd8r] shows three bars at once on a wide stage")
    func wideRow() {
        #expect(Self.bars(on: Self.wideStage).first == [0, 1, 2])
    }

    @Test("[SR-d8d41f/AK-rf32] shows two bars at once on an upright stage")
    func uprightRow() {
        #expect(Self.bars(on: Self.uprightStage).first == [0, 1])
    }

    @Test("[SR-d8d41f/AK-pw9z] shows a loop that fits in a single row over the whole width")
    func shortLoop() throws {
        let time = Self.song.measures[2].start..<Self.song.measures[4].end
        let layout = Self.song.layout(of: time, visibility: .all, stage: Self.wideStage)
        let row = try #require(layout.rows.first)
        let end = NotationStyle.blocks.picture(of: row).x(of: time.upperBound)

        #expect(layout.rows.count == 1)
        #expect(row.range == time)
        #expect(end > Self.wideStage.width - NotationStyle.blocks.margin.half)
    }

    @Test("[SR-d8d41f/AK-n8ns] moves the bars of a loop together so that a single row shows it")
    func longerLoop() {
        let time = Self.song.measures[1].start..<Self.song.measures[4].end
        let rows = Self.song.layout(of: time, visibility: .all, stage: Self.wideStage).rows

        #expect(rows.map(\.range) == [time])
    }

    @Test("[SR-d8d41f/AK-mdk1] shows as many bars as the drummer wants")
    func chosenNumberOfBars() {
        let stage = Stage(width: Self.wideStage.width, height: Self.wideStage.height, barsPerRow: 2)

        #expect(Self.bars(on: stage).first == [0, 1])
    }

    @Test("[SR-ab76a8/AK-ryy4] shows the bar before a fill that would start the next row")
    func runUp() {
        #expect(Self.bars(on: Self.wideStage).contains([2, 3, 4]))
    }

    @Test("[SR-ab76a8/AK-rndc] moves a fill that a row would cut as a whole into the next row")
    func cutFill() {
        let rows = Self.bars(on: Self.wideStage, of: Self.songWithLongFill)

        #expect(rows.prefix(2) == [[0, 1, 2], [1, 2, 3]])
    }

    @Test("[SR-3652e2/AK-nhkh] keeps the row until its last bar")
    func stillRow() {
        let layout = Self.song.layout(of: Self.song.range, visibility: .all, stage: Self.wideStage)
        let lastBar = Self.song.measures[2]

        #expect(layout.row(at: 0) == 0)
        #expect(layout.row(at: lastBar.start - 1) == 0)
    }

    @Test("[SR-3652e2/AK-gw05] shows the next row from the start of the last bar that both share")
    func nextRow() {
        let layout = Self.song.layout(of: Self.song.range, visibility: .all, stage: Self.wideStage)
        let lastBar = Self.song.measures[2]
        let next = layout.row(at: lastBar.start)

        #expect(next == 1)
        #expect(layout.rows[next].range.lowerBound == lastBar.start)
    }

    @Test("[SR-3652e2/AK-yhyn] keeps the row until the end of a fill in its last bar")
    func stillFill() {
        let layout = Self.song.layout(of: Self.song.range, visibility: .all, stage: Self.uprightStage)
        let fill = Self.song.measures[3]
        let row = layout.row(at: fill.start)

        #expect(layout.row(at: fill.end - 1) == row)
        #expect(layout.row(at: fill.end) == row + 1)
    }

    @Test("[SR-29f155/AK-wbsh] hides the hits of a bar without a fill")
    func hiddenGroove() {
        let hidden = Self.notes(visibility: .fills).filter { Self.song.measures[0].contains($0.position) }

        #expect(hidden.isEmpty)
    }

    @Test("[SR-29f155/AK-ztsb] shows the hits of a bar with a fill")
    func shownFill() {
        let shown = Self.notes(visibility: .fills).filter { Self.song.measures[3].contains($0.position) }

        #expect(Set(shown.map(\.drum)).count == Self.fillBar.lines.count)
    }

    @Test("[SR-29f155/AK-g9cm] hides all hits for a drummer who plays by heart")
    func onlyOrder() {
        #expect(Self.notes(visibility: .order).isEmpty)
    }

    @Test("[SR-ff0089/AK-s96c] tells the start of a row under its first mark")
    func placeAtStart() throws {
        let layout = Self.song.layout(of: Self.song.range, visibility: .all, stage: Self.wideStage)
        let second = try #require(layout.rows.dropFirst().first)
        let start = NotationStyle.blocks.picture(of: second).x(of: second.range.lowerBound)
        let position = try #require(layout.position(atX: start, inRow: 1))

        #expect(abs(position - second.range.lowerBound) <= Timing.tolerance)
    }

    @Test("[SR-ff0089/AK-fpky] stays in the row beyond its end")
    func placeBeyondEnd() throws {
        let layout = Self.song.layout(of: Self.song.range, visibility: .all, stage: Self.wideStage)
        let first = try #require(layout.rows.first)
        let position = try #require(layout.position(atX: Self.wideStage.width * 2, inRow: 0))

        #expect(first.contains(position))
    }
}
