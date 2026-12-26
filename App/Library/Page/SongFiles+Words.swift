import Foundation
import SongFolder

nonisolated extension SongFiles {
    /// Tells what the file for a part is used for.
    ///
    /// A recording of the drums alone plays together with that of the song, which then should do without them.
    func use(of part: SongPart) -> String {
        switch part {
        case .band:
            drums == nil ? "Song" : "Song without drums"

        case .drums:
            "Drums"

        case .score:
            "Notes"
        }
    }

    /// Returns the name of the file for a part, or nothing if the song does not have it.
    ///
    /// Of a file from earlier times, the app only knows the format.
    func fileName(for part: SongPart) -> String? {
        file(for: part).map { file in
            originalNames[part]?.shownFileName ?? "\(file.pathExtension.uppercased()) file"
        }
    }
}
