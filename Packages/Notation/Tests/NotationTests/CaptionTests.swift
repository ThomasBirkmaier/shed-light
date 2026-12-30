import Testing

@testable import Notation

/// Checks what stands in the bars whose hits are hidden.
@Suite
struct CaptionTests {
    /// The width of a letter as a share of the size of the text; the letters of the font are narrower.
    private static let letterShare: Double = 0.56
    /// A stage of an iPhone on its side.
    private static let stage = Stage(width: 830, height: 250)
    /// A song with a fill in its second bar.
    private static let song = TabSong([
        .groove([.snare: "----X-------X---", .kick: "X-------X-------"]),
        .fill([.highTom: "--------XXXX----", .snare: "XXXX----XXXX----"]),
        .groove([.snare: "----X-------X---", .kick: "X-------X-------"])
    ])

    /// The texts in the bars of a row.
    private static func labels(
        visibility: Visibility,
        style: NotationStyle = .blocks,
        scale: Double = 8
    ) throws -> [Label] {
        let layout = song.layout(visibility: visibility, stage: stage, style: style, scale: scale)
        return style.picture(of: try #require(layout.rows.first)).hits().compactMap { mark in
            guard case .label(let label) = mark else {
                return nil
            }
            return label
        }
    }

    @Test("[SR-29f155/AK-jnts] shows the order of the bars in every style", arguments: NotationStyle.allCases)
    func order(style: NotationStyle) throws {
        #expect(try Self.labels(visibility: .order, style: style).map(\.text) == ["Verse", "2", "3"])
    }

    @Test(
        "[SR-29f155/AK-jnts] shows as much of a name as has room in its bar",
        arguments: zip([8, 4, 3, 2, 1], ["Verse", "Verse", "Ve…", nil, nil]))
    func narrowBars(scale: Double, text: String?) throws {
        let layout = Self.song.layout(visibility: .order, stage: Self.stage, style: .blocks, scale: scale)
        let picture = NotationStyle.blocks.picture(of: try #require(layout.rows.first))
        let end = picture.x(of: Self.song.measures[0].end)
        let label = try Self.labels(visibility: .order, scale: scale).first

        #expect(label?.text == text)
        #expect(label.map { $0.origin.x + Double($0.text.count) * $0.size * Self.letterShare <= end } ?? true)
    }

    @Test("[SR-29f155/AK-hd4g] names only the bars without a fill")
    func besideFills() throws {
        #expect(try Self.labels(visibility: .fills).map(\.text) == ["Verse", "3"])
    }

    @Test("[SR-29f155/AK-d6rn] leaves the bars empty for a drummer who knows the song by heart")
    func beats() throws {
        #expect(try Self.labels(visibility: .beats).isEmpty)
        #expect(try Self.labels(visibility: .all).isEmpty)
    }
}
