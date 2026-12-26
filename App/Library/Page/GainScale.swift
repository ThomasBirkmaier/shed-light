import PracticeCore

/// The bar on which a finger changes how much louder a song plays: from the smallest gain at its left end to the
/// largest one at its right end.
enum GainScale {
    /// The steps in decibels in which a finger changes the gain; the ear needs no smaller ones.
    private static let step: Double = 0.5

    /// Returns the place of a gain on the bar, from 0 to 1.
    static func share(of decibels: Double) -> Double {
        let range: ClosedRange<Double> = SongGain.supportedDecibels
        return ((decibels - range.lowerBound) / (range.upperBound - range.lowerBound)).clamped(to: 0...1)
    }

    /// Returns the gain in decibels at a place on the bar, which is a whole number of steps.
    static func decibels(at share: Double) -> Double {
        let range: ClosedRange<Double> = SongGain.supportedDecibels
        let gain: Double = range.lowerBound + share * (range.upperBound - range.lowerBound)
        return ((gain / step).rounded() * step).clamped(to: range)
    }
}
