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

    /// The song in the terms of the package.
    var noted: NotedSong { NotedSong(measures: measures, fills: fills, score: score) }

    /// Puts bars one after the other.
    init(_ tabs: [Tab]) {
        let bars: [Measure] = tabs.reduce(into: []) { bars, tab in
            let start = bars.last?.end ?? 0
            bars.append(
                Measure(
                    start: start,
                    end: start + tab.length,
                    beatLength: tab.beatLength,
                    number: bars.count + 1,
                    caption: bars.isEmpty ? "Verse" : String(bars.count + 1)
                )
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

    /// The rows of the song.
    func layout(
        visibility: Visibility,
        stage: Stage,
        style: NotationStyle,
        scale: Double
    ) -> StageLayout {
        StageLayout(song: noted, visibility: visibility, stage: stage, style: style, scale: scale)
    }
}
