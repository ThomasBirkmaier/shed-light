extension NotesCamera {
    /// What plays while the stage shows a frame.
    struct Scene: Equatable {
        /// The start of a song that stands still.
        static let start: Self = .init(
            position: 0,
            loop: nil,
            isSection: false,
            restingLoop: nil,
            isPlaying: false,
            startCount: 0,
            isScrubbed: false
        )

        /// The time that the drummer hears, or the one to which a finger moves the song.
        var position: Double
        /// The bars that repeat, or nothing if the whole song does.
        var loop: Range<Double>?
        /// Tells whether the bars that repeat are a section and not those that the drummer marked.
        var isSection: Bool
        /// The bars that repeated before the whole song did, or nothing if there are none.
        var restingLoop: Range<Double>?
        /// Tells whether the song plays.
        var isPlaying: Bool
        /// The number of times that the drummer started the song.
        var startCount: Int
        /// Tells whether a finger moves the song.
        var isScrubbed: Bool
    }
}
