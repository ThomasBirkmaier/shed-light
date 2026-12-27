import Foundation
import SongFolder

/// The places of the recordings of a song.
nonisolated struct RecordingFiles: Sendable {
    /// The file with the band, or nothing if the song has none.
    let band: URL?
    /// The file with only the drums, or nothing if the song has none.
    let drums: URL?
}

nonisolated extension SongFiles {
    /// The places of the recordings of the song.
    var recordingFiles: RecordingFiles { RecordingFiles(band: audio, drums: drums) }
}
