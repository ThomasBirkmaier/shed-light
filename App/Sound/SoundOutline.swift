/// How loud a recording is from moment to moment, for a picture of it.
nonisolated struct SoundOutline: Sendable {
    /// The number of values per second, so that a hit stands alone also where the picture is large.
    private static let rate: Double = 500
    /// The number of samples in a value.
    private static let samplesPerValue: Int = .init(Recording.sampleRate / rate)

    /// The loudest sample of each value, compared to the full loudness.
    private var values: [Float] = []
    /// The loudest sample since the last value.
    private var peak: Float = 0
    /// The number of samples since the last value.
    private var count: Int = 0
    /// The loudest value so far.
    private var loudest: Float = 0

    /// Tells whether nothing sounds.
    var isSilent: Bool { loudest <= 0 }

    /// Adds the next samples of a recording.
    ///
    /// - Parameters:
    ///   - left: The samples for the left ear.
    ///   - right: As many samples for the right ear.
    mutating func append(left: [Float], right: [Float]) {
        for (first, second): (Float, Float) in zip(left, right) {
            peak = max(peak, abs(first), abs(second))
            count += 1
            if count == Self.samplesPerValue {
                values.append(peak)
                loudest = max(loudest, peak)
                peak = 0
                count = 0
            }
        }
    }

    /// Returns the loudness of a stretch of the recording compared to its loudest moment, from 0 to 1.
    ///
    /// It is 0 before and after the recording. A stretch between two values has the loudness of the one before.
    func loudness(in seconds: Range<Double>) -> Double {
        guard !isSilent else {
            return 0
        }
        let first: Int = .init((seconds.lowerBound * Self.rate).rounded(.down))
        let last: Int = max(first + 1, Int((seconds.upperBound * Self.rate).rounded(.down)))
        let stretch: Range<Int> = (first..<last).clamped(to: values.indices)
        return Double((values[stretch].max() ?? 0) / loudest)
    }
}
