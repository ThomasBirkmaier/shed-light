/// Pieces of the same length from the same places of a recording, one after the other.
struct SoundPieces {
    /// The smallest mean correlation of two recordings that share sound.
    ///
    /// In a loud song, it is about 0.2 for the drums in it, and at most 0.01 for the drums and the same song without
    /// them.
    private static let leastCorrelation: Double = 0.05
    /// The correlation above which two recordings are the same one, such as a song with a click and without it.
    private static let sameCorrelation: Double = 0.9
    /// The energy of a sample below which a piece is silent.
    private static let silence: Double = 1e-10
    /// The share of its usual energy that a recording must have wherever a part of it sounds.
    private static let leastEnergy: Double = 0.5
    /// The share of the moments that must speak against one direction.
    private static let leastGapShare: Double = 0.002
    /// How many times more moments must speak against one direction than against the other one.
    private static let leastGapRatio: Int = 5
    /// The share of the moments that can speak against one direction in two recordings of the same song.
    ///
    /// The drums alone pause much more often. They can correlate just as well with a song in which the others are quiet
    /// or play low notes.
    private static let mostGapShareOfSame: Double = 0.1

    /// The samples of all pieces.
    let samples: [Float]
    /// The number of samples in a piece.
    let length: Int
    /// The number of samples in a moment, which is shorter than the pause between two strokes.
    let momentLength: Int

    /// The number of pieces.
    private var count: Int { samples.count / length }

    /// Returns a part of each piece.
    ///
    /// - Parameters:
    ///   - offset: The place in the piece at which the part starts.
    ///   - newLength: The number of samples in the part.
    /// - Returns: The parts.
    func cut(from offset: Int, to newLength: Int) -> Self {
        let parts: [Float] = (0..<count).flatMap { piece in
            samples[piece * length + offset..<piece * length + offset + newLength]
        }
        return Self(samples: parts, length: newLength, momentLength: momentLength)
    }

    /// Returns the pieces in which both recordings sound, with the energy that they share there.
    func sounding(with other: Self) -> [(place: Range<Int>, shared: SharedSound)] {
        (0..<min(count, other.count))
            .map { piece in
                let place: Range<Int> = piece * length..<(piece + 1) * length
                return (place, SharedSound(changesOf: samples[place], and: other.samples[place]))
            }
            .filter { _, shared in min(shared.first, shared.second) > Self.silence * Double(length) }
    }

    /// Compares the recording with another one that starts at the same moment.
    func comparison(with other: Self) -> SoundComparison {
        let pieces: [SharedSound] = sounding(with: other).map(\.shared)
        let correlation: Double = pieces.reduce(0) { sum, piece in sum + piece.correlation }
        guard correlation > Self.leastCorrelation * Double(max(pieces.count, 1)) else {
            return .different
        }
        let end: Int = min(count, other.count) * length
        let whole: SharedSound = pieces.reduce(.silence, +)
        let plain: SharedSound = .init(samples[..<end], other.samples[..<end])
        let isSame: Bool = min(whole.correlation, plain.correlation) >= Self.sameCorrelation
        let share: Double = isSame ? Self.mostGapShareOfSame : Self.leastGapShare
        let least: Double = share * Double(end / momentLength)
        // How loud each recording is in the other one, if it is in it.
        let gaps: Int = gapCount(in: other, before: end, gain: whole.shared / whole.second)
        let otherGaps: Int = other.gapCount(in: self, before: end, gain: whole.shared / whole.first)
        if Double(gaps) >= least, gaps > Self.leastGapRatio * otherGaps {
            // The other one sounds on where this one is silent.
            return .isInOther
        }
        let isWhole: Bool = Double(otherGaps) >= least && otherGaps > Self.leastGapRatio * gaps
        return isWhole ? .holdsOther : .overlapping
    }

    /// Counts the moments at which this recording is too quiet to hold another one.
    ///
    /// - Parameters:
    ///   - other: The other recording.
    ///   - end: The sample at which the shorter one of both ends.
    ///   - gain: How loud the other recording is in this one, if it is in it.
    /// - Returns: The number of the moments.
    private func gapCount(in other: Self, before end: Int, gain: Double) -> Int {
        stride(from: 0, to: end, by: momentLength).count { start in
            let place: Range<Int> = start..<start + momentLength
            let moment: SharedSound = .init(changesOf: samples[place], and: other.samples[place])
            return moment.first < Self.leastEnergy * gain * gain * moment.second
        }
    }
}
