/// Tells how far a recording is shifted against the MIDI file of the same song.
///
/// A music program and an audio format can both add a little silence at the start of a recording.
public struct AudioAlignment: Hashable, Sendable {
    /// A shift of the recording in moments and in seconds, with the share of the recording that it explains.
    private struct Candidate {
        let shift: Double
        let offset: Double
        let share: Double

        /// Returns the share after a loss for each second of the shift.
        func likelihood(loss: Double) -> Double { share * (1 - abs(offset) * loss) }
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

    /// The share of the recording that the strokes must explain.
    private static let minimumExplainedShare: Double = 0.02

    /// The share by which the best shift must be better than every other one.
    ///
    /// In a song with one beat from start to end, a shift by a quarter note explains the recording just as well.
    private static let minimumLead: Double = 0.015

    /// The share that a shift loses for each second of its size, because a small shift is more likely.
    private static let slightLoss: Double = 0.015

    /// The share that a shift loses for each second of its size if the recording does not decide between several ones.
    private static let strongLoss: Double = 0.2

    /// The share of the strokes that must be heard in the recording.
    ///
    /// Music without the drums has the tempo of the song, but at most places of a stroke no sound starts.
    private static let minimumHeardShare: Double = 0.7

    /// The largest shift in seconds that takes part in the comparison.
    ///
    /// A recording that starts later than the app looks for would otherwise pass for one that starts a beat earlier.
    private static let searchedOffset: Double = 1.6

    /// The number of shifts to compare for each moment.
    ///
    /// With fewer of them, a shift that lies between two moments loses against one that lies on a moment.
    private static let shiftsPerMoment: Int = 4

    /// The number of moments from the start of a sound to the moment at which it shows best.
    private static let delay: Double = 1

    /// Two shifts that are at most this number of seconds apart are the same one.
    private static let samePlace: Double = 0.025

    /// The error in seconds with which the comparison finds a shift at most.
    private static let tolerance: Double = 0.005

    /// The second of the recording at which the song starts; it is negative if the recording lacks the very start.
    ///
    /// If the comparison is not sure, this is the most likely one, or 0 if the recording does not have the strokes.
    public let offset: Double

    /// Tells whether the recording leaves little doubt about the shift.
    public let isReliable: Bool

    /// Compares the strokes of a song with the starts of the sounds in its recording.
    public static func measure(_ song: Song, against onsets: AudioOnsets) -> Self {
        let fit: StrokeFit = .init(
            groups: Self.groups(of: song, frameDuration: onsets.frameDuration),
            curve: Self.normalized(onsets.strengths)
        )
        let reach: Int = .init(Self.searchedOffset / onsets.frameDuration) * Self.shiftsPerMoment
        let candidates: [Candidate] = (-reach...reach).map { step in
            let shift: Double = .init(step) / Double(Self.shiftsPerMoment)
            return Candidate(
                shift: shift,
                offset: (shift - Self.delay) * onsets.frameDuration,
                share: fit.explainedShare(at: shift)
            )
        }
        let near: [Candidate] = candidates.filter { other in abs(other.offset) <= Self.largestOffset }
        let clear: Candidate? = Self.clearWinner(of: candidates)
        guard let best: Candidate = clear ?? Self.likeliest(of: near, loss: Self.strongLoss),
            best.share > Self.minimumExplainedShare,
            fit.heardShare(at: best.shift) > Self.minimumHeardShare
        else {
            return .unknown
        }
        return Self(
            offset: best.offset,
            isReliable: clear != nil && abs(best.offset) <= Self.largestOffset + Self.tolerance
        )
    }

    /// Returns the best shift if it is better than every other one, or nothing if several ones are about as good.
    private static func clearWinner(of candidates: [Candidate]) -> Candidate? {
        guard let best: Candidate = Self.likeliest(of: candidates, loss: Self.slightLoss) else {
            return nil
        }
        let limit: Double = best.likelihood(loss: Self.slightLoss) / (1 + Self.minimumLead)
        let rivals: [Candidate] = candidates.filter { other in
            abs(other.offset - best.offset) > Self.samePlace
        }
        return rivals.contains { rival in rival.likelihood(loss: Self.slightLoss) >= limit } ? nil : best
    }

    /// Returns the shift that is the most likely one if large ones lose the given share for each second.
    private static func likeliest(of candidates: [Candidate], loss: Double) -> Candidate? {
        candidates.max { first, second in first.likelihood(loss: loss) < second.likelihood(loss: loss) }
    }

    /// Returns the moments of the strokes in each family that has enough of them.
    private static func groups(of song: Song, frameDuration: Double) -> [[Double]] {
        Self.families
            .map { family in
                let strokes: [DrumNote] = song.notes.filter { note in family.contains(note.instrument.lane) }
                let places: Set<Double> = Set(
                    strokes.map { note in song.tempoMap.seconds(at: note.position) / frameDuration }
                )
                return places.sorted()
            }
            .filter { places in places.count >= Self.minimumGroupSize }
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
