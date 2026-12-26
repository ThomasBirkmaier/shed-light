import CoreFoundation
import PracticeCore

/// Where the sections and the bars of a song stand on the song line.
///
/// Every bar gets the same width, whatever its length, because a drummer counts bars.
struct RibbonMap {
    /// The space between two sections in points.
    private static let gap: CGFloat = 2

    /// The song.
    private let song: Song
    /// The width of a bar in points.
    private let barWidth: CGFloat

    /// Lays out a song.
    init(song: Song, width: CGFloat) {
        self.song = song
        barWidth = width / CGFloat(max(song.practiceBars.count, 1))
    }

    /// The width of a section.
    func width(of section: Section) -> CGFloat {
        max(CGFloat(section.bars.count) * barWidth - Self.gap, 1)
    }

    /// The distance of a place from the start of the line.
    func x(of position: Position) -> CGFloat {
        let index: Int = song.practiceBarIndex(at: position)
        let range: PositionRange = song.practiceBars[index].range
        let passed: CGFloat = .init(range.lowerBound.distance(to: position)) / CGFloat(range.length)
        return (CGFloat(index) + min(passed, 1)) * barWidth
    }

    /// The bar at a distance from the start of the line.
    func barIndex(at x: CGFloat) -> Int {
        min(max(Int(x / barWidth), 0), song.practiceBars.count - 1)
    }

    /// The parts of a section that its fills cover, from 0 to 1.
    func fills(in section: Section) -> [ClosedRange<CGFloat>] {
        let start: CGFloat = x(of: section.range.lowerBound)
        let whole: CGFloat = .init(section.bars.count) * barWidth
        return song.spots
            .filter { spot in spot.kind == .fill && spot.range.overlaps(section.range) }
            .map { spot in
                let first: CGFloat =
                    (x(of: max(spot.range.lowerBound, section.range.lowerBound)) - start) / whole
                let last: CGFloat =
                    (x(of: min(spot.range.upperBound, section.range.upperBound)) - start) / whole
                return first...max(first, last)
            }
    }
}
