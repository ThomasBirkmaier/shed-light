/// Decides which part of a song a stage shows as long as no finger moves the notes.
///
/// All times are sixteenth notes from the start of the song.
public struct StageView: Sendable {
    /// The free space at the right edge of the stage in points.
    private static let trailingSpace: Double = 4
    /// The share of the usual width with which a sixteenth note makes do so that a fill and the bar before it fit.
    private static let fillShare: Double = 0.8
    /// The space beside a loop: a share of its length and a share of its usual bar, both sides together.
    private static let edgeShare: Double = 0.02
    private static let edgeBars: Double = 0.5
    /// How much of the music after a fill has to be in view so that the stage stands still until the fill is over: a
    /// beat of four sixteenth notes.
    private static let landing: Double = 4

    /// The song.
    private let song: NotedSong
    /// The indices of the bars that each fill reaches into.
    private let fills: [ClosedRange<Int>]
    /// The width in points that a sixteenth note gets in the whole song.
    private let readingStep: Double
    /// The width in points that a sixteenth note of a short loop gets.
    private let widestStep: Double
    /// The distance from the left edge of the stage to the start of what it shows, in points.
    public let margin: Double
    /// The width in points that the stage has for the notes.
    public let room: Double

    /// The end of the song.
    public var end: Double { song.end }

    /// The usual length of a bar.
    public var usualBar: Double { song.usualBar }

    /// The shortest and the longest part that the stage can show: a bar and the whole song.
    public var lengths: ClosedRange<Double> {
        let least = min(song.usualBar, max(1, song.end))
        return least...max(least, song.end)
    }

    /// Prepares the view of a song.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - stage: The place where the notes stand.
    ///   - style: The style of the notes; it decides how wide the names are.
    public init(of song: NotedSong, on stage: Stage, style: NotationStyle) {
        self.song = song
        readingStep = stage.narrowestStep
        widestStep = stage.widestStep
        margin = style.margin
        room = max(1, stage.width - style.margin - Self.trailingSpace)
        fills = song.fills.compactMap { fill in
            let bars = song.measures.indices.filter { Timing.overlap(song.measures[$0].range, fill) }
            return bars.first.flatMap { first in bars.last.map { first...$0 } }
        }
    }

    /// The part of the song that shows a loop as a whole.
    ///
    /// The loop stands in the middle, with a part of the bars beside it. A short one shows more of them, because larger
    /// notes would not be easier to read.
    ///
    /// - Parameter loop: The time of the loop.
    /// - Returns: The part.
    public func window(around loop: Range<Double>) -> Range<Double> {
        let length = loop.upperBound - loop.lowerBound
        let bars = song.measures.filter { Timing.overlap($0.range, loop) }.map(\.length).sorted()
        let bar = bars.isEmpty ? song.usualBar : bars[bars.count.half]
        let withEdges = length + length * Self.edgeShare + bar * Self.edgeBars
        let shown = max(withEdges, room / widestStep)
        let start = loop.lowerBound - (shown - length).half
        return kept(start..<start + shown)
    }

    /// The length of the part that the stage shows while the whole song plays.
    ///
    /// It has room for as many bars as a drummer can read, and for every fill with the bar before it unless that would
    /// make the notes too small.
    ///
    /// - Parameter zoom: How many times larger than usual the drummer wants the notes.
    /// - Returns: The length.
    public func length(zoom: Double) -> Double {
        let step = readingStep * zoom
        let bar = song.usualBar
        let comfortable = max(bar, (room / step / bar + Timing.tolerance).rounded(.down) * bar)
        let wanted = fills.map { fill in
            song.measures[fill.upperBound].end - song.measures[max(0, fill.lowerBound - 1)].start
        }
        .filter { room / $0 >= step * Self.fillShare }
        .reduce(comfortable, max)
        return wanted.clamped(to: lengths)
    }

    /// How many times larger than usual the notes are while the stage shows a part of this length.
    public func zoom(ofLength length: Double) -> Double {
        room / length / readingStep
    }

    /// The part of the song that starts with the bar that plays at a time.
    ///
    /// - Parameters:
    ///   - position: The time.
    ///   - length: The length of the part.
    /// - Returns: The part; if a bar is longer than that, the part starts at the time itself.
    public func page(at position: Double, length: Double) -> Range<Double> {
        let bar = song.measures.last { $0.start <= position + Timing.tolerance }?.start ?? 0
        let start = position - bar < length - Timing.tolerance ? bar : position
        return kept(start..<start + length)
    }

    /// The time at which the stage moves on while the music plays, so that the bar that starts then comes first.
    ///
    /// That is usually the last bar that the stage shows as a whole. So a drummer who plays the last visible bar
    /// already sees what follows. A fill at the edge comes into view with the bar before and the one after it if there
    /// is room for all of them.
    ///
    /// - Parameters:
    ///   - window: The part that the stage shows.
    ///   - end: The end of what plays.
    /// - Returns: The time, or nothing if the stage shows that end.
    public func turn(from window: Range<Double>, until end: Double) -> Double? {
        guard window.upperBound < min(end, song.end) - Timing.tolerance else {
            return nil
        }
        let measures = song.measures
        let last = measures.partitioningIndex { $0.end > window.upperBound + Timing.tolerance } - 1
        guard last >= 0, measures[last].start > window.lowerBound + Timing.tolerance else {
            return window.upperBound
        }
        guard let fill = fills.first(where: { $0.contains(last) }) else {
            return measures[last].start
        }
        let isInView = fill.upperBound == last
        if isInView, measures[last].end <= window.upperBound - Self.landing + Timing.tolerance {
            return measures[last].end
        }
        let isAhead = { (time: Double) in time > window.lowerBound + Timing.tolerance }
        let before = measures[max(0, fill.lowerBound - 1)].start
        let after = measures[min(measures.count - 1, fill.upperBound + 1)].end
        if isAhead(before), after - before <= window.upperBound - window.lowerBound + Timing.tolerance {
            return before
        }
        if isAhead(measures[fill.lowerBound].start) {
            return measures[fill.lowerBound].start
        }
        return isInView ? measures[last].end : measures[last].start
    }

    /// Moves a part of the song so that it lies within the song, and gives it a length that the stage can show.
    ///
    /// - Parameter window: The part.
    /// - Returns: The part.
    public func kept(_ window: Range<Double>) -> Range<Double> {
        let length = (window.upperBound - window.lowerBound).clamped(to: lengths)
        let start = window.lowerBound.clamped(to: 0...max(0, song.end - length))
        return start..<start + length
    }
}
