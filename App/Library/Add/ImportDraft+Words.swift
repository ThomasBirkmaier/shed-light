import Foundation
import SongFolder

/// How the app names the files of a song that waits.
extension ImportDraft {
    /// Tells what the file for a part is used for.
    ///
    /// The app hears whether the song still has its drums in it.
    func use(of part: SongPart) -> String {
        switch part {
        case .band:
            comparison == nil ? "Song" : hasDrumsTwice ? "Song with drums" : "Song without drums"

        case .drums:
            "Drums"

        case .score:
            "Notes"
        }
    }

    /// Returns the name of the file for a part, or nothing if the song does not have it.
    ///
    /// Without a new file, the song keeps the one in the library.
    func fileName(for part: SongPart) -> String? {
        let new: URL? = part == .score && keepsScore ? nil : files.file(for: part)
        return new?.lastPathComponent.shownFileName ?? replaced?.files?.fileName(for: part)
    }
}
