import Foundation
import SongFolder
import Testing

@testable import ShedLight

/// New files beside a library, for which a test chooses the songs and the parts like a drummer.
struct ImportDesk {
    /// The length of each song.
    private static let barCount: Int = 8

    /// The files of a test.
    let folder: WorkFolder
    /// The library with the songs Alpha and Beta.
    let shelf: SongShelf
    /// The new songs.
    let tray: ImportTray

    /// The names of the recordings of the first song: the song and its drums.
    var parts: [String?] {
        guard let draft: ImportDraft = tray.drafts.first else {
            return []
        }
        return [draft.files.audio, draft.files.drums].map(\.?.lastPathComponent)
    }

    /// Prepares a library with two songs.
    init() async throws {
        folder = try .init()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Library")))
        for name: String in ["Alpha", "Beta"] {
            let old: ImportTray = folder.tray(for: shelf)
            let files: URL = try folder.writeSong("Old/\(name)", lateBy: 0)
            await old.add([files.appendingPathExtension("mid"), files.appendingPathExtension("wav")])
            _ = try shelf.add(try #require(old.ready.first), drumMap: old.drumMap)
        }
        tray = folder.tray(for: shelf)
    }

    /// Writes a recording with this number of clicks, so that recordings differ.
    func record(_ name: String, clicks count: Int) throws -> URL {
        let clicks: [Double] = (0..<count).map(Double.init)
        return try folder.write(WAVFile.bytes(clicks: clicks, duration: Double(count + 1)), to: "\(name).wav")
    }

    /// Writes a MIDI file.
    func score(_ name: String) throws -> URL {
        try folder.write(MIDIFile.bytes(bars: Self.barCount, keys: []), to: "\(name).mid")
    }

    /// Lets the drummer choose a new recording of the first song, or none.
    func choose(_ name: String?, as part: RecordingPart) async throws {
        let draft: ImportDraft = try #require(tray.drafts.first)
        let file: ImportFile? = tray.recordings(for: draft).first { file in file.name == name }
        #expect(file?.name == name)
        await tray.choose(file, as: part, for: draft)
    }
}
