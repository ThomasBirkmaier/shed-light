import Foundation
import SongFolder

/// How the app names the files of a song that waits.
extension ImportDraft {
    /// One line for each file, and one for each recording that stays in the library.
    var fileLines: [String] {
        let stored: String = "as in the library"
        let band: String? = files.audio?.lastPathComponent ?? (audio == nil ? nil : stored)
        let onlyDrums: String? = files.drums?.lastPathComponent ?? (drums == nil ? nil : stored)
        return [
            band.map { name in "Song: \(name)" },
            onlyDrums.map { name in "Drums: \(name)" },
            "MIDI: \(keepsScore ? stored : files.midi.lastPathComponent)",
            band == nil && onlyDrums == nil ? "Without a recording, the app plays only the click." : nil
        ]
        .compactMap(\.self)
    }

    /// The words on the button that gives the recordings the other part, or nothing without a new recording.
    var swapTitle: String? {
        switch (files.audio, files.drums) {
        case (.some, .some):
            "Swap song and drums"

        case (.some, .none):
            "This recording holds only the drums"

        case (.none, .some):
            "This recording holds the song"

        case (.none, .none):
            nil
        }
    }
}
