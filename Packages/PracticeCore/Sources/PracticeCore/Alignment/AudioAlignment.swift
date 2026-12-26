/// Tells how far a recording is shifted against its song.
///
/// A music program puts the start of the exported drums at the start of the MIDI file, even if the recording starts
/// many bars earlier. Audio formats also add a little silence at the start of a recording.
public struct AudioAlignment: Hashable, Sendable {
    /// A shift of the recording in moments and in seconds, with the share of the recording that it explains.
    private struct Candidate {
        let shift: Double
        let offset: Double
        let share: Double
    }

    /// The result if the recording and the song do not show any connection.
    public static let unknown: Self = .init(offset: 0, isFound: false, isReliable: false)

    /// Drums and cymbals that sound alike and therefore have the same strength in a recording.
    private static let families: [Set<DrumLane>] = [
        [.kick], [.snare], [.floorTom, .tom1, .tom2, .tom3], [.hiHat], [.ride],
        [.china, .crashLeft, .crashRight, .splash], [.other]
    ]

    /// The number of strokes that a group needs to have a strength of its own.
    private static let minimumGroupSize: Int = 4

    /// The share of the recording that the strokes must explain.
    private static let minimumExplainedShare: Double = 0.03

    /// The share by which the best shift must be better than every other one.
    ///
    /// In a song with one beat from start to end, a shift by a bar explains the recording almost as well.
    private static let minimumLead: Double = 0.015

    /// The share of the strokes that must be heard in the recording.
    ///
    /// Music without the drums has the tempo of the song, but at many places of a stroke no sound starts.
    private static let minimumHeardShare: Double = 0.7

    /// The share of the strokes that must be heard for a comparison without doubt.
    private static let clearHeardShare: Double = 0.8

    /// The number of shifts that the rough search hands over to the exact comparison.
    private static let candidateCount: Int = 60

    /// The number of moments by which the rough search can miss a shift, in both directions.
    private static let roughness: Int = 6

    /// The number of shifts to compare for each moment.
    ///
    /// With fewer of them, a shift that lies between two moments loses against one that lies on a moment.
    private static let shiftsPerMoment: Int = 4

    /// The number of moments before the first stroke and after the last one that count, too.
    private static let margin: Double = 25

    /// The number of moments from the start of a sound to the moment at which it shows best.
    private static let delay: Double = 1

    /// Two shifts that are at most this number of seconds apart are the same one.
    private static let samePlace: Double = 0.025

    /// The second of the recording at which the song starts; it is negative if the recording starts later.
    ///
    /// If the comparison is not sure, this is the most likely one, or 0 if the recording does not have the strokes.
    public let offset: Double

    /// Tells whether the recording has the strokes at all.
    public let isFound: Bool

    /// Tells whether the recording leaves little doubt about the shift.
    public let isReliable: Bool

    /// Compares the strokes of a song with the starts of the sounds in its recording.
    public static func measure(_ song: Song, against onsets: AudioOnsets) -> Self {
        let groups: [[Double]] = Self.groups(of: song, frameDuration: onsets.frameDuration)
        let curve: [Double] = Self.normalized(onsets.strengths)
        let fit: StrokeFit = .init(groups: groups, curve: curve, margin: Self.margin)
        let candidates: [Candidate] = StrokeSearch(groups: groups, curve: curve)
            .bestShifts(count: Self.candidateCount)
            .flatMap { shift in Self.candidates(near: shift, in: fit, frameDuration: onsets.frameDuration) }
        guard let best: Candidate = candidates.max(by: { first, second in first.share < second.share }),
            best.share > Self.minimumExplainedShare
        else {
            return .unknown
        }
        let heardShare: Double = fit.heardShare(at: best.shift)
        guard heardShare > Self.minimumHeardShare else {
            return .unknown
        }
        let hasRival: Bool = candidates.contains { other in
            abs(other.offset - best.offset) > Self.samePlace
                && other.share * (1 + Self.minimumLead) >= best.share
        }
        return Self(
            offset: best.offset,
            isFound: true,
            isReliable: !hasRival && heardShare > Self.clearHeardShare
        )
    }

    /// Returns the exact shifts near one that the rough search found.
    private static func candidates(near shift: Int, in fit: StrokeFit, frameDuration: Double) -> [Candidate] {
        (0..<Self.shiftsPerMoment).flatMap { part in
            let first: Double = Double(shift - Self.roughness) + Double(part) / Double(Self.shiftsPerMoment)
            return fit.explainedShares(from: first, count: Self.roughness + 1 + Self.roughness)
                .enumerated()
                .map { index, share in
                    let exact: Double = first + Double(index)
                    return Candidate(shift: exact, offset: (exact - Self.delay) * frameDuration, share: share)
                }
        }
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
