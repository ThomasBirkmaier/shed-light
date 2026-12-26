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

    /// Listens to a file from the start to the end.
    ///
    /// - Parameter file: The place of the recording.
    /// - Returns: What the app heard, and a few pieces of the sound, to find the recording again in another one.
    /// - Throws: The error of the system if it cannot read the file.
    @concurrent
    static func listen(to file: URL) async throws -> (analysis: Self, print: SoundPrint) {
        var analysis: Self = .init()
        var print: SoundPrint = .init(sampleRate: Recording.sampleRate)
        try AudioFileReader.readPieces(of: file) { left, right in
            let mix: [Float] = zip(left, right).map(+)
            analysis.onsets.append(mix.span)
            print.append(mix.span)
            analysis.frameCount += mix.count
        }
        return (analysis, print)
    }
}
