import Foundation

/// The samples of a recording, ready for the engine.
nonisolated struct Recording: Sendable {
    /// The number of samples per second for each ear; the system converts them for the device if needed.
    static let sampleRate: Double = 48_000

    /// A recording without samples.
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
    ///
    /// The reading ends early if its task is cancelled.
    @concurrent
    static func read(_ file: URL) async throws -> Self {
        var recording: Self = .init()
        try AudioFileReader.readPieces(of: file) { left, right in
            try Task.checkCancellation()
            recording.left += left
            recording.right += right
        }
        guard !recording.left.isEmpty else {
            throw SoundError.emptyRecording
        }
        return recording
    }

    /// Lets some work use the samples of both ears where they are, because a copy takes much memory.
    func withSamples<Result>(
        _ use: (_ left: UnsafeBufferPointer<Float>, _ right: UnsafeBufferPointer<Float>) throws -> Result
    ) rethrows -> Result {
        try left.withUnsafeBufferPointer { left in
            try right.withUnsafeBufferPointer { right in try unsafe use(left, right) }
        }
    }
}
