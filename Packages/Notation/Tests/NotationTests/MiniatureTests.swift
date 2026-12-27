import Testing

@testable import Notation

/// Checks the picture of a song in miniature.
@Suite
struct MiniatureTests {
    /// The boxes among the marks that are filled with a color.
    private static func boxes(in marks: [Mark], tint: Tint) -> [Box] {
        marks.compactMap { mark in
            guard case .fill(.box(let box, _, _), tint) = mark else {
                return nil
            }
            return box
        }
    }

    /// The bars of a drum with the fills among them.
    private static func miniature(of tabs: [Tab]) -> Miniature {
        let song = TabSong(tabs)
        return Miniature(measures: song.measures, score: song.score, fills: song.fills)
    }

    @Test
    func `[SR-c9317b/AK-m345] puts each hit at its time on the line of its drum`() {
        let miniature = Self.miniature(of: [.groove([.kick: "X-------X-------", .snare: "----X-------X---"])])

        let marks = miniature.hits(ofBars: 0..<1, step: 10, height: 40)

        let kicks = Self.boxes(in: marks, tint: Palette.kick)
        let snares = Self.boxes(in: marks, tint: Palette.snare)
        #expect(kicks.map { $0.x.rounded(.down) } == [0, 80])
        #expect(snares.map { $0.x.rounded(.down) } == [40, 120])
        #expect((kicks.first?.y ?? 0) > (snares.first?.y ?? 0))
    }

    @Test
    func `[SR-c9317b/AK-m345] marks a fill on the ground and leaves out bars that the song does not have`() {
        let miniature = Self.miniature(of: [.groove([.kick: "X---"]), .fill([.kick: "X---"])])

        let marks = miniature.ground(ofBars: 0..<9, step: 1.25, height: 40, hasLines: true, isInLoop: false)

        let fills = Self.boxes(in: marks, tint: Palette.fillField)
        let lines = Self.boxes(in: marks, tint: Palette.measureLine)
        #expect(fills == [Box(x: 20, y: 0, width: 20, height: 40)])
        #expect(lines.map { $0.x + $0.width.half } == [0, 20, 40])
    }

    @Test
    func `[SR-c9317b/AK-m345] keeps the hits of a fast figure apart in a narrow bar`() {
        let miniature = Self.miniature(of: [.groove([.snare: "XXXXXXXXXXXXXXXX"])])

        let marks = miniature.hits(ofBars: 0..<1, step: 1.5, height: 80)
        let snares = Self.boxes(in: marks, tint: Palette.snare)

        #expect(snares.count == 16)
        #expect(zip(snares, snares.dropFirst()).allSatisfy { $0.x + $0.width < $1.x })
    }

    @Test
    func `[SR-0e0108/AK-x7dq] puts the hits of a bar where they sound`() {
        let miniature = Self.miniature(of: [
            .groove([.kick: "X---X---X---X---"]), .groove([.kick: "X---X---X---X---"])
        ])

        // The song slows down in the middle of the second bar.
        let marks = miniature.hits(ofBar: 1, height: 40) { $0 < 24 ? $0 - 16 : 8 + ($0 - 24) * 2 }

        let kicks = Self.boxes(in: marks, tint: Palette.kick)
        #expect(kicks.map { $0.x.rounded(.down) } == [0, 4, 8, 16])
        #expect(miniature.hits(ofBar: 2, height: 40) { $0 }.isEmpty)
    }
}
