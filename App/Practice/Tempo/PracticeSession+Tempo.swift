import PracticeCore

/// The place of the tempo on its bar.
extension PracticeSession {
    /// Returns the place of a tempo on the bar, from 0 for the slowest one to 1 for the fastest one.
    func share(ofTempo tempo: Int) -> Double {
        let supported: ClosedRange<Int> = supportedBeatsPerMinute
        return Double(tempo - supported.lowerBound)
            / Double(max(1, supported.upperBound - supported.lowerBound))
    }
}
