import Foundation
import PracticeCore
import SongFolder

/// Listens to recordings and remembers what it heard, because reading a recording takes long.
final class RecordingEar {
    /// The number of recordings of which the ear remembers the sound: all of a song, each of several megabytes.
    private static let capacity: Int = Hearing.mostRecordings

    /// What the ear heard in each recording.
    private var analyses: [URL: RecordingAnalysis] = [:]
    /// The sound of the last recordings, the newest one at the end.
    private var prints: [(file: URL, print: SoundPrint)] = []
    /// What two recordings have in common.
    private var comparisons: [[URL]: SoundComparison] = [:]

    /// Compares the sound of two recordings away from the main thread.
    @concurrent
    private static func compare(_ one: SoundPrint, with other: SoundPrint) async -> SoundComparison {
        one.comparison(with: other)
    }

    /// Listens to a recording unless the ear has heard it already.
    ///
    /// - Parameter file: The place of the recording.
    /// - Returns: What the ear heard.
    /// - Throws: The error of the system if it cannot read the file.
    func listen(to file: URL) async throws -> RecordingAnalysis {
        if let known: RecordingAnalysis = analyses[file] {
            return known
        }
        return try await hear(file).analysis
    }

    /// Finds out whether one of two recordings sounds in the other one.
    ///
    /// - Parameters:
    ///   - one: The place of a recording.
    ///   - other: The place of the recording that it is compared with.
    /// - Returns: What the recordings have in common.
    /// - Throws: The error of the system if it cannot read one of the files.
    func compare(_ one: URL, with other: URL) async throws -> SoundComparison {
        if let known: SoundComparison = comparisons[[one, other]] {
            return known
        }
        let comparison: SoundComparison = await Self.compare(
            try await print(of: one),
            with: try await print(of: other)
        )
        comparisons[[one, other]] = comparison
        comparisons[[other, one]] = comparison.reversed
        return comparison
    }

    /// Returns the sound of a recording.
    private func print(of file: URL) async throws -> SoundPrint {
        if let known: SoundPrint = prints.first(where: { entry in entry.file == file })?.print {
            return known
        }
        return try await hear(file).print
    }

    /// Reads a recording and remembers what is in it.
    ///
    /// - Throws: `SoundError.emptyRecording` if the file holds no sound, or `SoundError.unreadableRecording`.
    private func hear(_ file: URL) async throws -> (analysis: RecordingAnalysis, print: SoundPrint) {
        let heard: (analysis: RecordingAnalysis, print: SoundPrint) =
            try await RecordingAnalysis.listen(to: file)
        guard heard.analysis.duration > 0 else {
            // A song with such a recording stays silent, so the drummer has to know it before it counts.
            throw SoundError.emptyRecording
        }
        analyses[file] = heard.analysis
        prints = prints.suffix(Self.capacity - 1) + [(file, heard.print)]
        return heard
    }
}
