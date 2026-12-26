@testable import Notation

/// A song that is written in tabs.
struct TabSong {
    /// The bars of the song.
    let measures: [Measure]
    /// The times of the fills; bars with a fill that follow each other hold a single one.
    let fills: [Range<Double>]
    /// The hits of the song.
    let score: Score

    /// The time from the start to the end of the song.
    var range: Range<Double> { 0..<(measures.last?.end ?? 0) }

    /// Puts bars one after the other.
    init(_ tabs: [Tab]) {
        let bars: [Measure] = tabs.reduce(into: []) { bars, tab in
            let start = bars.last?.end ?? 0
            let caption = Caption(
                text: bars.isEmpty ? "Verse" : String(bars.count + 1),
                tint: tab.isFill ? Palette.fill.tint : Palette.kick.tint
            )
            bars.append(
                Measure(start: start, end: start + tab.length, beatLength: tab.beatLength, caption: caption)
            )
        }
        measures = bars
        fills = zip(tabs, bars).filter { tab, _ in tab.isFill }.reduce(into: []) { fills, entry in
            let isLonger = fills.last?.upperBound == entry.1.start
            let start = isLonger ? fills.removeLast().lowerBound : entry.1.start
            fills.append(start..<entry.1.end)
        }
        score = Score(strokes: zip(tabs, bars).flatMap { $0.strokes(in: $1) })
    }

    /// The rows that show a part of the song in the style with blocks.
    func layout(of time: Range<Double>, visibility: Excerpt.Visibility, stage: Stage) -> StageLayout {
        StageLayout(
            excerpt: Excerpt(range: time, measures: measures, fills: fills, visibility: visibility),
            score: score,
            stage: stage,
            style: .blocks
        )
    }
}
