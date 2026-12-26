import Testing

@testable import Notation

/// Checks where the bars of a whole song stand in the overview.
@Suite
struct SongMapTests {
    /// The sections of a song in the usual lengths.
    private static let sections: [Range<Int>] = [0..<8, 8..<16, 16..<24, 24..<28, 28..<36]
    /// The place for the page on an iPhone on its side.
    private static let wideStage = Stage(width: 850, height: 290, barsPerRow: nil)
    /// The place for the page on an upright iPhone.
    private static let uprightStage = Stage(width: 410, height: 560, barsPerRow: nil)

    @Test("[SR-c9317b/AK-yffv] shows a long song without scrolling")
    func longSong() {
        let song = [0..<8, 8..<48, 48..<68]
        let map = SongMap(sections: song, barsPerLine: nil, stage: Stage(width: 830, height: 300))

        #expect(map.bars.count == 68)
        #expect(map.bars.allSatisfy { $0.x + $0.width <= 830 && $0.y + $0.height <= 300 })
        #expect(map.height <= 300)
    }

    @Test("shows each section as one line if they fit", arguments: [wideStage, uprightStage])
    func wholeSong(stage: Stage) {
        let map = SongMap(sections: Self.sections, barsPerLine: nil, stage: stage)

        #expect(map.height == stage.height)
        #expect(map.lines.map(\.bars) == Self.sections)
        #expect(map.hasRuler)
    }

    @Test("[SR-c9317b/AK-n8pf] starts a new line at every section")
    func sectionLines() {
        let map = SongMap(sections: [0..<3, 3..<7], barsPerLine: 8, stage: Self.wideStage)

        #expect(map.lines.map(\.bars) == [0..<3, 3..<7])
        #expect(map.lines.map(\.section) == [0, 1])
    }

    @Test("[SR-c9317b/AK-ksh6] goes on in the next line after the chosen number of bars")
    func longSection() {
        let map = SongMap(sections: [0..<10], barsPerLine: 8, stage: Self.wideStage)

        #expect(map.lines.map(\.bars) == [0..<8, 8..<10])
        #expect(map.lines.map(\.offset) == [0, 8])
        #expect(!map.hasRuler)
    }

    @Test("[SR-6a493f/AK-c39z] makes the bars larger with every step, up to two in a line")
    func levels() {
        let map = SongMap(sections: Self.sections, barsPerLine: nil, stage: Self.uprightStage)
        let widths = map.levels.map { count in
            SongMap(sections: Self.sections, barsPerLine: count, stage: Self.uprightStage).bars[0].width
        }

        #expect(map.levels == [8, 6, 4, 2])
        #expect(widths == widths.sorted())
    }

    @Test("finds the bar under a finger")
    func barAtPlace() {
        let map = SongMap(sections: Self.sections, barsPerLine: 4, stage: Self.wideStage)

        for (index, box) in map.bars.enumerated() {
            #expect(map.bar(atX: box.x + box.width.half, y: box.y + box.height.half) == index)
        }
        #expect(map.bar(atX: 0, y: 0) == 0)
        #expect(map.bar(atX: Self.wideStage.width, y: map.height) == 35)
    }

    @Test("copes with a song without a section")
    func emptySong() {
        let map = SongMap(sections: [], barsPerLine: nil, stage: Self.wideStage)

        #expect(map.bars.isEmpty)
        #expect(map.bar(atX: 1, y: 1) == 0)
    }
}
