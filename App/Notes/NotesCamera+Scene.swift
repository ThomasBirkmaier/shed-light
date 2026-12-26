extension NotesCamera {
    /// What plays while the stage shows a frame.
    struct Scene: Equatable {
        /// The start of a song that stands still.
        static let start: Self = .init(
            position: 0,
            loop: nil,
            isSection: false,
            restingLoops: [],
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
        /// The bars that do not repeat and that a touch can bring back.
        var restingLoops: [RestingLoop]
        /// Tells whether the song plays.
        var isPlaying: Bool
        /// The number of times that the drummer started the song.
        var startCount: Int
        /// Tells whether a finger moves the song.
        var isScrubbed: Bool

        /// Tells whether the drummer chose another loop or started the song since another moment, so that the stage
        /// goes to what plays now.
        func hasOtherView(than old: Self) -> Bool {
            loop != old.loop || isSection != old.isSection || startCount != old.startCount
        }
    }
}
