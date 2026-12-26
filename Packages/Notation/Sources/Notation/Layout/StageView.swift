/// Decides which part of a song a stage shows as long as no finger changes the view.
///
/// All times are sixteenth notes from the start of the song.
public struct StageView: Sendable {
    /// The free space at the right edge of the stage in points.
    private static let trailingSpace: Double = 4
    /// The place of the stick on the stage while the notes flow below it, as a share of the room for the notes.
    ///
    /// Most of the stage shows what comes next, and the rest what the drummer just played.
    public static let stickShare: Double = 0.3
    /// The space beside a loop: a share of its length and a share of its usual bar, both sides together.
    private static let edgeShare: Double = 0.02
    private static let edgeBars: Double = 0.5
    /// The song.
    private let song: NotedSong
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

    /// The part of the song that shows a section as a whole without another size of the notes.
    ///
    /// - Parameters:
    ///   - section: The time of the section, which stands in the middle.
    ///   - length: The length of the part.
    /// - Returns: The part, or nothing if the section has no room in it.
    public func window(around section: Range<Double>, length: Double) -> Range<Double>? {
        let free = length - (section.upperBound - section.lowerBound)
        guard free >= -Timing.tolerance else {
            return nil
        }
        let start = section.lowerBound - free.half
        return kept(start..<start + length)
    }

    /// The length of the part that the stage shows while the whole song plays: as much as a drummer can read.
    ///
    /// - Parameter zoom: How many times larger than usual the drummer wants the notes.
    /// - Returns: The length.
    public func length(zoom: Double) -> Double {
        (room / readingStep / zoom).clamped(to: lengths)
    }

    /// How many times larger than usual the notes are while the stage shows a part of this length.
    public func zoom(ofLength length: Double) -> Double {
        room / length / readingStep
    }

    /// The part of the song in which a time stands at the place of the stick.
    ///
    /// At both ends of the song, the part reaches beyond it, so that the stick never leaves its place. A part that is
    /// as long as the song shows all of it.
    ///
    /// - Parameters:
    ///   - position: The time.
    ///   - length: The length of the part.
    ///   - share: The place of the time in the part, from 0 to 1.
    /// - Returns: The part.
    public func flow(at position: Double, length: Double, share: Double = stickShare) -> Range<Double> {
        guard length < song.end - Timing.tolerance else {
            return 0..<max(length, song.end)
        }
        let start = position - length * share
        return start..<start + length
    }

    /// Moves a part of the song with a finger, up to the ends of the song.
    ///
    /// A part that reaches beyond them, because the notes flow, starts to move from where it is.
    ///
    /// - Parameters:
    ///   - window: The part.
    ///   - time: How far it moves forward, or back if it is negative.
    /// - Returns: The new part, which has the same length.
    public func moved(_ window: Range<Double>, by time: Double) -> Range<Double> {
        let length = window.upperBound - window.lowerBound
        let first = min(0, window.lowerBound)
        let start = (window.lowerBound + time)
            .clamped(to: first...max(first, song.end - length, window.lowerBound))
        return start..<start + length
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
    /// Gives a part of the song another place or another length.
    ///
    /// A part that already reaches beyond the ends of the song, because the notes flow, may stay there, so that nothing
    /// jumps. It never gets further beyond them.
    ///
    /// - Parameters:
    ///   - window: The new part.
    ///   - old: The part before.
    /// - Returns: The new part with a length that the stage can show.
    public func kept(_ window: Range<Double>, after old: Range<Double>) -> Range<Double> {
        let length = (window.upperBound - window.lowerBound).clamped(to: lengths)
        guard length < song.end - Timing.tolerance else {
            return kept(window)
        }
        let first = min(0, old.lowerBound)
        let last = max(first, max(song.end, old.upperBound) - length)
        let start = window.lowerBound.clamped(to: first...last)
        return start..<start + length
    }
}
