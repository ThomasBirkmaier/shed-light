import Testing

@testable import Notation

/// Checks how a song is cut into rows.
@Suite
struct StageLayoutTests {
    /// A stage of an iPhone on its side.
    private static let stage = Stage(width: 654, height: 246)
    /// A bar with a fill.
    private static let fillBar = Tab.fill([.highTom: "--------XXXX----", .snare: "XXXX----XXXX----"])
    /// A bar without a fill.
    private static let calmBar = Tab.groove([.snare: "----X-------X---", .kick: "X-------X-------"])
    /// A song with a fill in its fourth and one in its last bars.
    private static let song = TabSong([
        calmBar, calmBar, calmBar, fillBar, calmBar, calmBar, calmBar, fillBar, fillBar
    ])
    /// A song in which the hands never leave the drums.
    private static let fills = TabSong(
        Array(repeating: Tab.fill([.snare: "XXXXXXXXXXXXXXX-", .highTom: "---------------X"]), count: 6)
    )

    /// The rows of a song.
    private static func layout(
        of song: TabSong = song,
        visibility: Visibility = .all,
        style: NotationStyle = .blocks,
        scale: Double = 12
    ) -> StageLayout {
        song.layout(visibility: visibility, stage: stage, style: style, scale: scale)
    }

    /// The hits in one bar of the song.
    private static func notes(inBar index: Int, visibility: Visibility) -> [Note] {
        layout(visibility: visibility).rows.flatMap(\.ownNotes)
            .filter { song.measures[index].contains($0.position) }
    }

    @Test(
        "[SR-d8d41f/AK-vzww] puts each bar once and without a gap beside the one before it",
        arguments: [0.3, 2, 12, 40])
    func neighbors(scale: Double) {
        let rows = Self.layout(scale: scale).rows

        #expect(rows.first?.range.lowerBound == 0)
        #expect(rows.last?.range.upperBound == 144)
        #expect(zip(rows, rows.dropFirst()).allSatisfy { $0.range.upperBound == $1.range.lowerBound })
        #expect(rows.flatMap(\.ownNotes).count == Self.song.score.notes.count)
    }

    @Test("[SR-d8d41f/AK-dyx7] finds the rows that show a part of the song")
    func visibleRows() {
        let layout = Self.layout()

        #expect(layout.rows(in: 0..<144) == layout.rows.indices)
        #expect(layout.rows(in: 33..<40).map { layout.rows[$0].range } == [32..<64])
        #expect(layout.rows(in: 30..<40).count == 2)
        #expect(layout.rows(in: 32..<64).count == 1)
    }

    @Test("[SR-29f155/AK-wbsh] hides the hits of a bar without a fill")
    func hiddenGroove() {
        #expect(Self.notes(inBar: 0, visibility: .fills).isEmpty)
    }

    @Test("[SR-29f155/AK-ztsb] shows the hits of a bar with a fill")
    func shownFill() {
        #expect(Set(Self.notes(inBar: 3, visibility: .fills).map(\.drum)).count == Self.fillBar.lines.count)
    }

    @Test("[SR-29f155/AK-g9cm] hides all hits for a drummer who plays by heart")
    func onlyOrder() {
        #expect(Self.layout(visibility: .order).rows.flatMap(\.ownNotes).isEmpty)
    }

    @Test(
        "[SR-d8d41f/AK-q7c3] leads the line of the hands into the next row",
        arguments: [NotationStyle.blocks, .handPath])
    func handLine(style: NotationStyle) {
        let row = Self.layout(of: Self.fills, style: style).rows[0]
        let picture = style.picture(of: row)
        let end = picture.x(of: row.range.upperBound)

        #expect(picture.hits().compactMap(\.bounds).contains { $0.x < end - 1 && $0.x + $0.width > end })
    }

    @Test("[SR-d8d41f/AK-c5rj] numbers the beats as long as there is room for the numbers")
    func numbers() {
        func texts(scale: Double) -> [String] {
            let row = Self.layout(scale: scale).rows[0]
            return NotationStyle.blocks.picture(of: row).ground(during: nil).compactMap { mark in
                guard case .label(let label) = mark else {
                    return nil
                }
                return label.text
            }
        }

        #expect(texts(scale: 12).prefix(5) == ["1", "2", "3", "4", "1"])
        #expect(texts(scale: 3).isEmpty)
        #expect(texts(scale: 0.9).isEmpty)
    }
}
