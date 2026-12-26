import Testing

@testable import Notation

/// Checks what stands in the bars whose hits are hidden.
@Suite
struct CaptionTests {
    /// The width of a letter as a share of the size of the text; the bold letters of the font are narrower.
    private static let letterShare: Double = 0.42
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
        visibility: Excerpt.Visibility,
        stage: Stage = stage,
        style: NotationStyle = .blocks
    ) throws -> [Label] {
        let layout = song.layout(of: song.range, visibility: visibility, stage: stage)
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

    @Test("[SR-29f155/AK-jnts] keeps a name inside its bar", arguments: [830, 260, 130, 80])
    func narrowBars(width: Int) throws {
        let narrow = Stage(width: Double(width), height: 250, barsPerRow: 3)
        let layout = Self.song.layout(of: Self.song.range, visibility: .order, stage: narrow)
        let picture = NotationStyle.blocks.picture(of: try #require(layout.rows.first))
        let end = picture.x(of: Self.song.measures[0].end)
        for label in try Self.labels(visibility: .order, stage: narrow).prefix(1) {
            #expect(label.origin.x + Double(label.text.count) * label.size * Self.letterShare <= end)
        }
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
