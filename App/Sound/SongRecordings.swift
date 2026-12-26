import Foundation
import SongFolder

/// The recordings of a song, which start at the same moment.
nonisolated struct SongRecordings: Sendable {
    /// The recordings of a song without any.
    static let silence: Self = .init(band: .silence, drums: .silence)

    /// The band, with the drums in it unless they have a recording of their own; without samples if there is none.
    let band: Recording
    /// The drums alone; without samples if they have no recording of their own.
    let drums: Recording

    /// The length of the longer one in seconds, or nothing if the song has no recording.
    var duration: TimeInterval? {
        let longer: TimeInterval = max(band.duration, drums.duration)
        return longer > 0 ? longer : nil
    }

    /// Reads the recordings of a song, both at once.
    ///
    /// - Throws: The error of a file that the app cannot read.
    static func read(from files: SongFiles) async throws -> Self {
        async let bandSamples: Recording = read(files.audio)
        async let drumSamples: Recording = read(files.drums)
        return Self(band: try await bandSamples, drums: try await drumSamples)
    }

    /// Reads a recording, or takes one without samples if there is no file.
    private static func read(_ file: URL?) async throws -> Recording {
        guard let file: URL else {
            return .silence
        }
        return try await Recording.read(file)
    }
}
