import Foundation

nonisolated extension SongFiles {
    /// Finds the file for a part of the song, or nothing if the song does not have it.
    private func file(for part: SongPart) -> URL? {
        switch part {
        case .band:
            audio

        case .drums:
            drums

        case .score:
            midi
        }
    }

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
        file(for: part).map { file in originalNames[part] ?? "\(file.pathExtension.uppercased()) file" }
    }
}
