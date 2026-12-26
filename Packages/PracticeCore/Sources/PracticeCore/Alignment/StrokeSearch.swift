/// Looks through a whole recording for the shifts at which strokes fit it, in steps of a few moments.
///
/// It is rough, so it takes little time even for a long recording.
struct StrokeSearch {
    /// The number of moments in a step.
    private static let stepLength: Int = 4

    /// The number of moments around a step in which a sound can start, so none falls between two steps.
    private static let reach: Int = 3

    /// The number of steps before the first stroke and after the last one that count, too.
    private static let margin: Double = 6

    /// The number of strokes that takes part at most, so a very long song does not take much longer.
    private static let maximumStrokeCount: Int = 5_000

    /// The number of steps by which a recording can start later than the strokes at most, about an hour.
    ///
    /// A broken MIDI file can last for months, and comparing all of it would never end.
    private static let maximumDelay: Int = 450_000

    /// The strokes and the recording in steps.
    private let fit: StrokeFit

    /// The number of steps by which the recording can start later than the strokes.
    private let delay: Int

    /// The number of steps in the recording.
    private let length: Int

    /// Creates the search for groups of strokes and the curve of a recording, both in moments.
    init(groups: [[Double]], curve: [Double]) {
        let peaks: [Double] = stride(from: 0, to: curve.count, by: Self.stepLength).map { step in
            curve[max(step - Self.reach, 0)...min(step + Self.reach, curve.count - 1)].max() ?? 0
        }
        let strokeCount: Int = groups.reduce(0) { sum, group in sum + group.count }
        let distance: Int = strokeCount / Self.maximumStrokeCount + 1
        let steps: [Set<Double>] = groups.map { group in
            Set(
                stride(from: 0, to: group.count, by: distance).map { index in
                    (group[index] / Double(Self.stepLength)).rounded()
                }
            )
        }
        fit = StrokeFit(groups: steps.map(Array.init), curve: peaks, margin: Self.margin)
        delay = Int(min(steps.joined().max() ?? 0, Double(Self.maximumDelay)))
        length = peaks.count
    }

    /// Returns the shifts in moments that fit better than their neighbors, the best ones first.
    func bestShifts(count: Int) -> [Int] {
        let shares: [Double] = fit.explainedShares(from: Double(-delay), count: delay + length)
        return shares.indices
            .filter { index in
                let isRising: Bool = index == 0 || shares[index - 1] <= shares[index]
                return isRising && (index + 1 == shares.count || shares[index + 1] <= shares[index])
            }
            .sorted { first, second in shares[first] > shares[second] }
            .prefix(count)
            .map { index in (index - delay) * Self.stepLength }
    }
}
