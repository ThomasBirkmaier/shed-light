/// How much of the song its line shows, and which part.
///
/// A sixteenth note has the same width in every long song and in every loop, so the picture never changes its size: it
/// shows what is near the time that plays. A song that nearly has room fills the line. Times are sixteenth notes from
/// the start of the song, widths are points.
struct SongLineLayout: Equatable {
    /// The measures of the line in points unless a comment says otherwise.
    private enum Metrics {
        /// The width of a sixteenth note, with which a drummer still tells a fast beat from a slow one.
        static let sixteenth: Double = 0.7
        /// How much of this width is left at least where the whole song stands on the line, as a share.
        static let leastShare: Double = 0.75
        /// The space at both ends of the song or of a loop.
        static let edge: Double = 20
    }

    /// The width of the line.
    let width: Double
    /// The end of the song.
    let end: Double
    /// The width of a sixteenth note.
    let scale: Double
    /// Tells whether the whole song stands on the line.
    let showsAll: Bool

    /// The length of the part of the song that has room on the line.
    var length: Double { width / scale }

    /// Describes the line of a song.
    ///
    /// - Parameters:
    ///   - width: The width of the line.
    ///   - end: The end of the song.
    init(width: Double, end: Double) {
        self.width = width
        self.end = end
        let fitting: Double = (width - Metrics.edge - Metrics.edge) / max(end, 1)
        showsAll = fitting >= Metrics.sixteenth * Metrics.leastShare
        scale = showsAll ? fitting : Metrics.sixteenth
    }

    /// Returns the time at the left edge of the line.
    ///
    /// In the whole song, the line flows below the stick, also at both ends. A loop stands still: it starts where the
    /// stick is in the whole song, so that the line shows what comes next, or it stands in the middle if it has no room
    /// there. A loop that is longer than the line flows too.
    ///
    /// - Parameters:
    ///   - loop: The bars that repeat, or nothing if the whole song does.
    ///   - place: The time that plays.
    ///   - stick: The distance of the stick from the left edge of the line while the song flows below it.
    /// - Returns: The time, which lies before the song if there is space beside its start.
    func start(around loop: Range<Double>?, place: Double, stick: Double) -> Double {
        guard !showsAll else {
            return -Metrics.edge / scale
        }
        guard let loop: Range<Double>, loop.length * scale <= width - Metrics.edge - Metrics.edge else {
            return place - stick / scale
        }
        let isShort: Bool = stick + loop.length * scale <= width - Metrics.edge
        return isShort ? loop.lowerBound - stick / scale : loop.middle - length.half
    }

    /// Returns the time at the left edge of the line that is nearest to a given one and shows a part of the song.
    ///
    /// - Parameters:
    ///   - start: The given time.
    ///   - part: The part of the song.
    /// - Returns: The time.
    func start(near start: Double, showing part: Range<Double>) -> Double {
        let first: Double = part.upperBound + Metrics.edge / scale - length
        let last: Double = part.lowerBound - Metrics.edge / scale
        return showsAll ? start : start.clamped(to: min(first, last)...max(first, last))
    }

    /// Returns the time at the left edge itself, or the nearest one at which the stick could stand in the song.
    ///
    /// - Parameters:
    ///   - start: The time.
    ///   - stick: The distance of the stick from the left edge of the line while the song flows below it.
    /// - Returns: The time.
    func kept(_ start: Double, stick: Double) -> Double {
        showsAll ? -Metrics.edge / scale : start.clamped(to: -stick / scale...end - stick / scale)
    }
}
