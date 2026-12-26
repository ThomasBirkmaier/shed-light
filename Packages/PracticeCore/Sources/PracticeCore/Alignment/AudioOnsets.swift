/// Listens to a recording and keeps how strongly a sound starts at each moment.
///
/// The recording can come in pieces, so nobody has to hold all of it in memory.
public struct AudioOnsets: Sendable {
    /// The length of a moment in seconds, as near as whole samples allow.
    private static let targetFrameDuration: Double = 0.002

    /// The number of moments before a moment that its loudness is compared with.
    private static let memory: Int = 8

    /// The number of samples in a moment.
    private let frameLength: Int

    /// The length of a moment in seconds.
    let frameDuration: Double

    /// How strongly a sound starts at each complete moment.
    private(set) var strengths: [Double] = []

    /// The loudness of the moments before the current one, the latest at the end.
    private var recent: [Double] = []

    /// The energy of the high frequencies in the current moment.
    private var energy: Double = 0

    /// The number of samples in the current moment.
    private var count: Int = 0

    /// The two samples before the next one, the later one first.
    private var previous: (Double, Double) = (0, 0)

    /// Creates a listener for a recording with this number of samples per second.
    public init(sampleRate: Double) {
        let rate: Double = max(sampleRate, 1)
        frameLength = max(Int(min(rate * Self.targetFrameDuration, Double(Int32.max)).rounded()), 1)
        frameDuration = Double(frameLength) / rate
    }

    /// Listens to the next samples of the recording, mixed down to one channel.
    public mutating func append(_ samples: Span<Float>) {
        for index: Int in samples.indices {
            let sample: Double = .init(samples[index])
            // The second difference keeps the attacks of the drums and removes most of the bass.
            let bend: Double = sample - previous.0 - previous.0 + previous.1
            previous = (sample, previous.0)
            energy += bend * bend
            count += 1
            if count == frameLength {
                finishFrame()
            }
        }
    }

    /// Compares the loudness of the current moment with the one before it and starts the next moment.
    private mutating func finishFrame() {
        // The fourth root keeps a quiet stroke visible next to a loud one.
        let loudness: Double = (energy / Double(frameLength)).squareRoot().squareRoot()
        let isUsable: Bool = loudness.isFinite && recent.count == Self.memory
        let usual: Double = recent.reduce(0, +) / Double(Self.memory)
        strengths.append(isUsable ? max(loudness - usual, 0) : 0)
        recent = recent.suffix(Self.memory - 1) + [loudness.isFinite ? loudness : 0]
        if !loudness.isFinite {
            previous = (0, 0)
        }
        energy = 0
        count = 0
    }
}
