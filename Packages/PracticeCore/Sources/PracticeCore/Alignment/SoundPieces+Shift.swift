/// Finds the place of a recording in another one that starts a little earlier or later.
extension SoundPieces {
    /// Two pieces from the same place of both recordings.
    private typealias Pair = (one: ArraySlice<Float>, other: ArraySlice<Float>)

    /// The number of pieces that are enough to find the shift.
    private static let mostPieces: Int = 4
    /// The number of samples that count as one in the first, rough look.
    ///
    /// To try each shift with all samples would take several times as long as reading both recordings.
    private static let step: Int = 4

    /// Returns the energy of some samples.
    private static func energy(of samples: [Float]) -> Float {
        samples.reduce(0) { sum, sample in sum + sample * sample }
    }

    /// Returns what some samples have in common with others from a place on.
    private static func product(of samples: Span<Float>, and others: Span<Float>, from place: Int) -> Float {
        var sum: Float = 0
        for index: Int in samples.indices {
            sum += samples[index] * others[place + index]
        }
        return sum
    }

    /// Returns the means of a few samples each.
    private static func means(of samples: ArraySlice<Float>) -> ArraySlice<Float> {
        let starts: StrideTo<Int> = stride(
            from: samples.startIndex,
            to: samples.endIndex - step + 1,
            by: step
        )
        return starts.map { start in samples[start..<start + step].reduce(0, +) / Float(step) }[...]
    }

    /// Finds the shift with which pieces have the most in common.
    ///
    /// - Parameters:
    ///   - pairs: The pieces of both recordings.
    ///   - shifts: The shifts that are possible.
    /// - Returns: The most likely shift.
    private static func shift(of pairs: [Pair], within shifts: ClosedRange<Int>) -> Int {
        let most: Int = max(-shifts.lowerBound, shifts.upperBound)
        var sums: [Float] = .init(repeating: 0, count: shifts.count)
        for pair: Pair in pairs where pair.one.count > most + most {
            let piece: [Float] = SharedSound.changes(of: pair.one.dropFirst(most).dropLast(most))
            let range: [Float] = SharedSound.changes(of: pair.other)
            let energy: Float = Self.energy(of: piece) * Self.energy(of: range)
            for index: Int in sums.indices where energy > 0 {
                let place: Int = most + shifts.lowerBound + index
                sums[index] += product(of: piece.span, and: range.span, from: place) / energy.squareRoot()
            }
        }
        let best: Int = sums.indices.max { one, next in sums[one] < sums[next] } ?? 0
        return shifts.lowerBound + best
    }

    /// Finds how many samples later than in this recording the same sound starts in another one.
    ///
    /// - Parameters:
    ///   - other: The other recording.
    ///   - most: The largest shift in samples.
    /// - Returns: The most likely shift, which is below zero if the sound starts earlier in the other recording.
    func shift(to other: Self, atMost most: Int) -> Int {
        let loudest: [Pair] = sounding(with: other)
            .sorted { one, next in one.shared.loudness > next.shared.loudness }
            .prefix(Self.mostPieces)
            .map { piece in (samples[piece.place], other.samples[piece.place]) }
        let rough: [Pair] = loudest.map { pair in (Self.means(of: pair.one), Self.means(of: pair.other)) }
        let roughMost: Int = most / Self.step
        let guess: Int = Self.shift(of: rough, within: -roughMost...roughMost) * Self.step
        let reach: Int = Self.step + Self.step
        return Self.shift(of: loudest, within: (guess - reach...guess + reach).clamped(to: -most...most))
    }
}
