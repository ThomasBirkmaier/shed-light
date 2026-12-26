import Foundation

/// The samples of the band, ready for the engine.
nonisolated struct Recording: Sendable {
    /// The number of samples per second for each ear; the system converts them for the device if needed.
    static let sampleRate: Double = 48_000

    /// A song without a band.
    static let silence: Self = .init()

    /// The samples for the left ear.
    private(set) var left: [Float] = []
    /// The samples for the right ear.
    private(set) var right: [Float] = []

    /// The length in seconds.
    var duration: Double { Double(left.count) / Self.sampleRate }

    /// Creates a recording without samples.
    private init() {
        // Reading fills it.
    }

    /// Reads a file in any format that the iPhone can play and converts it to the sample rate of the engine.
    @concurrent
    static func read(_ file: URL) async throws -> Self {
        var recording: Self = .init()
        try AudioFileReader.readPieces(of: file) { left, right in
            recording.left += left
            recording.right += right
        }
        guard !recording.left.isEmpty else {
            throw SoundError.emptyRecording
        }
        return recording
    }
}
