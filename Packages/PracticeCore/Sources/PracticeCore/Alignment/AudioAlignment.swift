/// Tells how far a recording is shifted against the MIDI file of the same song.
///
/// A music program and an audio format can both add a little silence at the start of a recording.
public struct AudioAlignment: Hashable, Sendable {
    /// A shift of the recording in moments, with the share of the recording that the strokes then explain.
    private struct Candidate {
        let shift: Int
        let share: Double
    }

    /// The result if the recording and the song do not show any connection.
    public static let unknown: Self = .init(offset: 0, isReliable: false)

    /// The largest shift in seconds that the comparison looks for, in both directions.
    public static let largestOffset: Double = 0.5

    /// Drums and cymbals that sound alike and therefore have the same strength in a recording.
    private static let families: [Set<DrumLane>] = [
        [.kick], [.snare], [.floorTom, .tom1, .tom2, .tom3], [.hiHat], [.ride],
        [.china, .crashLeft, .crashRight, .splash], [.other]
    ]

    /// The number of strokes that a group needs to have a strength of its own.
    private static let minimumGroupSize: Int = 4

    /// The share by which the largest shift loses against no shift, because a small shift is more likely.
    private static let penalty: Double = 0.2

    /// The share of the recording that the strokes must explain.
    private static let minimumExplainedShare: Double = 0.02

    /// The share by which the best shift must be better than every other one.
    private static let minimumLead: Double = 0.03

    /// Two shifts that are at most this number of seconds apart are the same one.
    private static let samePlace: Double = 0.025

    /// The second of the recording at which the song starts; it is negative if the recording lacks the very start.
    public let offset: Double

    /// Tells whether the recording leaves little doubt about the shift.
    public let isReliable: Bool

    /// Compares the strokes of a song with the starts of the sounds in its recording.
    public static func measure(_ song: Song, against onsets: AudioOnsets) -> Self {
        let groups: [[Int]] = Self.groups(of: song, frameDuration: onsets.frameDuration)
        let curve: [Double] = Self.normalized(onsets.strengths)
        let fit: StrokeFit = .init(groups: groups, frameCount: curve.count)
        let reach: Int = .init(Self.largestOffset / onsets.frameDuration)
        let candidates: [Candidate] = (-reach...reach).map { shift in
            let distance: Double = Double(abs(shift)) / Double(max(reach, 1))
            let share: Double = fit.explainedShare(of: curve, shift: shift)
            return Candidate(shift: shift, share: share * (1 - distance * Self.penalty))
        }
        let nearby: Int = .init(Self.samePlace / onsets.frameDuration)
        guard let best: Candidate = candidates.max(by: { first, second in first.share < second.share }),
            let rival: Double = candidates.filter({ other in abs(other.shift - best.shift) > nearby })
                .map(\.share)
                .max(),
            best.share > Self.minimumExplainedShare,
            best.share > rival * (1 + Self.minimumLead)
        else {
            return .unknown
        }
        return Self(offset: Double(best.shift) * onsets.frameDuration, isReliable: true)
    }

    /// Returns the moments of the strokes in each family that has enough of them.
    private static func groups(of song: Song, frameDuration: Double) -> [[Int]] {
        Self.families
            .map { family in
                let strokes: [DrumNote] = song.notes.filter { note in family.contains(note.instrument.lane) }
                let frames: Set<Int> = Set(
                    strokes.map { note in Int(song.tempoMap.seconds(at: note.position) / frameDuration) }
                )
                return frames.sorted()
            }
            .filter { frames in frames.count >= Self.minimumGroupSize }
    }

    /// Returns the curve, a little smoothed, with the mean 0 and the variance 1, or nothing for a flat one.
    private static func normalized(_ strengths: [Double]) -> [Double] {
        let smooth: [Double] = strengths.indices.map { index in
            let near: ArraySlice<Double> = strengths[max(index - 1, 0)...min(index + 1, strengths.count - 1)]
            return near.reduce(0, +) / Double(near.count)
        }
        let count: Double = .init(max(smooth.count, 1))
        let mean: Double = smooth.reduce(0, +) / count
        let variance: Double =
            smooth.reduce(0) { sum, value in sum + (value - mean) * (value - mean) } / count
        guard variance > 0, variance.isFinite else {
            return []
        }
        let scale: Double = 1 / variance.squareRoot()
        return smooth.map { value in (value - mean) * scale }
    }
}
