/// What the line of the song shows in one frame.
///
/// All times in the song are sixteenth notes from its start.
struct SongLineScene: Equatable {
    /// The start of a song that stands still.
    static let start: Self = .init(
        place: 0,
        loop: nil,
        restingLoop: nil,
        notes: nil,
        stick: 0,
        isAside: false,
        isScrubbed: false
    )

    /// The time that the drummer hears, or the one to which a finger moves the song.
    var place: Double
    /// The bars that repeat, or nothing if the whole song does.
    var loop: Range<Double>?
    /// The bars that repeated before the whole song did, or nothing if there are none.
    var restingLoop: Range<Double>?
    /// The part of the song that the notes above show, or nothing without notes.
    var notes: Range<Double>?
    /// The distance of the stick from the left edge of the screen while the notes above flow below it, in points.
    var stick: Double
    /// Tells whether the drummer moved the notes away from the loop.
    var isAside: Bool
    /// Tells whether a finger moves the song.
    var isScrubbed: Bool
}
