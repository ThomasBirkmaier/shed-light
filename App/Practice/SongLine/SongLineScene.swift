/// What the line of the song shows in one frame.
///
/// All places count in bars from the start of the song.
struct SongLineScene {
    /// The start of a song that stands still.
    static let start: Self = .init(
        place: 0,
        loop: nil,
        restingLoop: nil,
        notes: nil,
        isAside: false,
        isScrubbed: false
    )

    /// The place that the drummer hears, or the one to which a finger moves the song.
    var place: Double
    /// The bars that repeat, or nothing if the whole song does.
    var loop: Range<Double>?
    /// The bars that repeated before the whole song did, or nothing if there are none.
    var restingLoop: Range<Double>?
    /// The bars that the notes above show, or nothing without notes.
    var notes: Range<Double>?
    /// Tells whether the drummer moved the notes away from the loop.
    var isAside: Bool
    /// Tells whether a finger moves the song.
    var isScrubbed: Bool
}
