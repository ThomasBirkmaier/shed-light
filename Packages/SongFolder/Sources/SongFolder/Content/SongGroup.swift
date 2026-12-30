public import struct Foundation.URL

/// A MIDI file with the recordings beside it that can belong to its song.
public struct SongGroup: Hashable, Codable, Sendable {
    /// The MIDI file.
    public let score: FolderFile
    /// The recordings: those with the strokes of the MIDI file, and others with their length and title.
    public let recordings: [FolderFile]

    /// All files, the MIDI file first.
    public var files: [FolderFile] { [score] + recordings }

    /// Asks what the recordings hold.
    ///
    /// - Parameter copies: The places at which the app can read the files, in their order.
    /// - Returns: The question, or nothing if there are fewer copies than files.
    public func question(about copies: [URL]) -> SoundQuestion? {
        guard let first: URL = copies.first, copies.count == files.count else {
            return nil
        }
        return SoundQuestion(score: first, recordings: Set(copies.dropFirst()))
    }

    /// Returns what the app heard in copies of the files as if it had read the files themselves.
    ///
    /// - Parameters:
    ///   - heard: The answer to the question about the copies.
    ///   - copies: The places of the copies in the order of the files.
    /// - Returns: The answer to the same question about the files.
    public func original(of heard: HeardRecordings, in copies: [URL]) -> HeardRecordings {
        heard.moved(to: Dictionary(zip(copies, files.map(\.url))) { first, _ in first })
    }

    /// Makes the song of the files.
    ///
    /// - Parameters:
    ///   - silent: The recordings in which the strokes do not sound.
    ///   - heard: What the app heard in copies of the files, or nothing if there is only one recording.
    /// - Returns: The song, or nothing if it stays open what each recording holds.
    func song(silent: [FolderFile], heard: HeardRecordings?) -> SongChange? {
        // The app hears these versions, so everything that comes after the last one is newer than the choice.
        let second: Int = files.map(\.version.second).max() ?? 0
        if let recording: FolderFile = recordings.first, recordings.count == 1 {
            return SongChange([.score: score, recording.namedPart ?? .band: recording], for: nil)
                .chosen(at: second)
        }
        guard let heard: HeardRecordings else {
            return nil
        }
        let found: [RecordingContent: FolderFile] =
            HeardGroup(recordings: recordings, silent: Set(silent), heard: heard).contents()
        guard let band: FolderFile = found[.band] ?? found[.everything] else {
            return nil
        }
        let parts: [SongPart: FolderFile?] = [.band: band, .drums: found[.drums], .score: score]
        return SongChange(parts.compactMapValues(\.self), for: nil)
            .leaving(recordings.filter { file in !found.isEmpty && file != band && file != found[.drums] })
            .chosen(at: second)
    }
}
