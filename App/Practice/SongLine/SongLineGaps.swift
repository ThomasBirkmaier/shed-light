/// The gaps that separate the sections on the line of the song, so that each of them is a column of its own.
///
/// A drummer sees by them what a tap will repeat.
enum SongLineGaps {
    /// The width of a gap in points.
    private static let width: Double = 2

    /// Returns the left and the right end of each gap in points from the first bar.
    ///
    /// - Parameters:
    ///   - sections: The sections of the song.
    ///   - scale: The width of a sixteenth note in points.
    /// - Returns: The ends; no gap is there before the first section and after the last one.
    static func places(between sections: [SongPicture.NamedSection], scale: Double) -> [Range<Double>] {
        sections.dropFirst().map { section in
            let start: Double = section.range.lowerBound * scale
            return start - width.half..<start + width.half
        }
    }
}
