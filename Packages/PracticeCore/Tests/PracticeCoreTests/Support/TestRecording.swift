@testable import PracticeCore

/// A recording that a test makes from the strokes of a song.
struct TestRecording {
    /// The number of samples in a second.
    static let sampleRate: Double = 8_000

    /// The length of the sound of a stroke in samples.
    private static let strokeLength: Int = 400

    /// The strength of noise that a drummer would not hear.
    private static let silence: Float = 0.001

    private static let kickLoudness: Float = 0.3

    private static let snareLoudness: Float = 0.9

    private static let otherLoudness: Float = 0.1

    /// The samples from the start to the end.
    private(set) var samples: [Float]

    /// The state of the noise.
    private var noise: Noise = .init(state: 1)

    /// Creates a recording without strokes.
    init(seconds: Double) {
        samples = []
        samples = (0..<Int(seconds * Self.sampleRate)).map { _ in noise.next() * Self.silence }
    }

    /// Returns the strength of an instrument.
    private static func loudness(of instrument: DrumInstrument) -> Float {
        switch instrument {
        case .kick:
            kickLoudness

        case .snare:
            snareLoudness

        default:
            otherLoudness
        }
    }

    /// Adds a sound that starts at once and fades away.
    mutating func strike(atSecond second: Double, loudness: Float) {
        let start = Int(second * Self.sampleRate)
        for offset in 0..<Self.strokeLength where samples.indices.contains(start + offset) {
            let rest = 1 - Float(offset) / Float(Self.strokeLength)
            samples[start + offset] += noise.next() * loudness * rest * rest
        }
    }

    /// Adds the strokes of a song, each drum with a loudness of its own.
    mutating func play(_ song: Song, shiftedBy shift: Double) {
        for note in song.notes {
            strike(
                atSecond: song.tempoMap.seconds(at: note.position) + shift,
                loudness: Self.loudness(of: note.instrument)
            )
        }
    }

    /// Compares the recording with a song.
    func alignment(with song: Song) -> AudioAlignment {
        var onsets = AudioOnsets(sampleRate: Self.sampleRate)
        onsets.append(samples.span)
        return AudioAlignment.measure(song, against: onsets)
    }
}
