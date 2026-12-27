import Foundation
import PracticeCore
import SongFolder

/// Puts a suggestion for files without a song into words.
extension SongChange {
    /// The names of the files.
    var fileNames: String {
        files.values.map(\.place.fileName).sorted().formatted(.list(type: .and))
    }

    /// Asks whether the files belong to the song, and whether one of them holds only the drums.
    func question(in library: Library) -> String {
        guard let song: LibrarySong = song.flatMap(library.song) else {
            let drums: String? = files[.drums].map { file in " with “\(file.place.fileName)” as the drums" }
            return "New song “\(name)”\(drums ?? "")?"
        }
        let parts: [String] = [SongPart.score, .band, .drums]
            .filter { part in files[part] != nil }
            .map(\.words)
        return "Use as the \(parts.formatted(.list(type: .and))) for “\(song.title)”?"
    }
}
