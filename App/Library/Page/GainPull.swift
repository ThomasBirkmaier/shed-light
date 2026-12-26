import PracticeCore

/// What a finger on the bar of the loudness makes of the gain that it found there.
struct GainPull {
    /// The place of the gain on the bar when the finger came down, from 0 to 1.
    let start: Double
    /// The gain in decibels that the drummer had chosen until then, or nothing if the app decided it.
    let chosen: Double?

    /// Remembers how loud a song plays when a finger comes down.
    init(on session: PracticeSession) {
        start = GainScale.share(of: session.gainDecibels)
        chosen = session.record.chosenGain
    }

    /// Returns the gain in decibels that the drummer has chosen after a way of the finger, given as a part of the bar.
    ///
    /// A finger that is back at its start chooses nothing new, so a gain that the app decided stays one.
    func choice(after way: Double) -> Double? {
        let decibels: Double = GainScale.decibels(at: start + way)
        return decibels == GainScale.decibels(at: start) ? chosen : decibels
    }
}
