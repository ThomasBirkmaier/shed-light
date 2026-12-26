/// Keeps short pieces from all over a recording, to find out whether another recording is in it.
///
/// A music program starts all recordings of a song at the same moment. So the drums alone are in a recording of
/// everything sample by sample, while the drums and a recording without them have nothing in common. Recordings in
/// different formats can start a few samples apart, so another place counts, too, if they fit there.
public struct SoundPrint: Sendable {
    /// The seconds from the end of one piece to the end of the next one.
    private static let period: Double = 4
    /// The length of a piece in seconds.
    private static let pieceDuration: Double = 0.5
    /// The length of a moment in seconds, which is shorter than the pause between two strokes.
    private static let momentDuration: Double = 0.01
    /// The most seconds that two recordings of a song can start apart, because each format begins with silence of its
    /// own length.
    private static let mostShift: Double = 0.05

    /// The number of samples from the end of one piece to the end of the next one, in a piece and in a moment.
    private let periodLength: Int
    private let pieceLength: Int
    private let momentLength: Int

    /// The number of samples so far.
    private var count: Int = 0
    /// The samples of the pieces.
    private var samples: [Float] = []

    /// The pieces that are complete.
    private var pieces: SoundPieces {
        SoundPieces(samples: samples, length: pieceLength, momentLength: momentLength)
    }

    /// Creates an empty print of a recording with this number of samples per second.
    public init(sampleRate: Double) {
        let rate: Double = min(max(sampleRate, 1 / Self.momentDuration), Double(Int32.max))
        momentLength = .init((rate * Self.momentDuration).rounded())
        pieceLength = momentLength * Int((Self.pieceDuration / Self.momentDuration).rounded())
        periodLength = momentLength * Int((Self.period / Self.momentDuration).rounded())
    }

    /// Takes the next samples of the recording, mixed down to one channel.
    public mutating func append(_ new: Span<Float>) {
        for index: Int in new.indices {
            let sample: Float = new[index]
            if count % periodLength >= periodLength - pieceLength {
                samples.append(sample.isFinite ? sample : 0)
            }
            count += 1
        }
    }

    /// Compares the recording with another one of the same song and with the same number of samples per second.
    public func comparison(with other: Self) -> SoundComparison {
        guard pieceLength == other.pieceLength else {
            return .different
        }
        let direct: SoundComparison = pieces.comparison(with: other.pieces)
        guard direct == .different else {
            return direct
        }
        let most: Int = .init(Double(pieceLength) * Self.mostShift / Self.pieceDuration)
        let shift: Int = pieces.shift(to: other.pieces, atMost: most)
        let length: Int = (pieceLength - abs(shift)) / momentLength * momentLength
        return pieces.cut(from: max(-shift, 0), to: length)
            .comparison(with: other.pieces.cut(from: max(shift, 0), to: length))
    }
}
