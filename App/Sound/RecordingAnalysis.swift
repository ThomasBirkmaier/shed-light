import Foundation
import PracticeCore

/// What the app hears in the recording of a song.
nonisolated struct RecordingAnalysis: Sendable {
    /// The moments at which sounds start.
    private(set) var onsets: AudioOnsets = .init(sampleRate: Recording.sampleRate)
    /// The number of samples for each ear.
    private var frameCount: Int = 0

    /// The length in seconds.
    var duration: Double { Double(frameCount) / Recording.sampleRate }

    /// Listens to a file from the start to the end without keeping its samples.
    @concurrent
    static func listen(to file: URL) async throws -> Self {
        var analysis: Self = .init()
        try AudioFileReader.readPieces(of: file) { left, right in
            let mix: [Float] = zip(left, right).map(+)
            analysis.onsets.append(mix.span)
            analysis.frameCount += mix.count
        }
        return analysis
    }
}
