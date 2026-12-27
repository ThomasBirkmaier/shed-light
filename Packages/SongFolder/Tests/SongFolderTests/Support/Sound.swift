/// What the app hears in a recording.
struct Sound {
    /// The length in seconds.
    var duration: Double = 200
    /// The title that the recording says about itself.
    var title: String?
    /// The paths of the MIDI files whose strokes sound in the recording.
    var scores: [String] = []
    /// The paths of the MIDI files whose strokes only seem to sound, because others play on the beat.
    var doubtfulScores: [String] = []
    /// The paths of the other recordings that sound in this one.
    var parts: [String] = []
}
