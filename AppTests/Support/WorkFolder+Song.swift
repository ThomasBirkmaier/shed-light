import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

extension WorkFolder {
    /// The beats without a stroke; if there were none, the strokes would fit the clicks at more than one distance.
    static let rests: Set<Int> = [3, 6, 7, 13, 18, 21] // swiftlint:disable:this no_magic_numbers - See above.

    /// Returns an empty tray for new songs.
    func tray(for shelf: SongShelf) -> ImportTray { tray(for: shelf, replacing: nil) }

    /// Returns an empty tray for a new version of a song, or for new songs.
    func tray(for shelf: SongShelf, replacing song: LibrarySong.ID?) -> ImportTray {
        ImportTray(
            for: shelf,
            replacing: song,
            folder: url.appending(path: "Tray \(UUID().uuidString)")
        ) {
            // No song is open.
        }
    }

    /// Writes the files of a song, whose recordings have names that say nothing.
    func writeParts() throws -> PartFiles {
        let bars: Int = 8
        let beatCount: Int = 32
        let secondsPerBeat: Double = MIDIFile.secondsPerBeat
        let duration: Double = Double(beatCount) * secondsPerBeat
        let clicks: [Double] = (0..<beatCount)
            .filter { beat in !Self.rests.contains(beat) }
            .map { beat in Double(beat) * secondsPerBeat }
        let drums: [Int16] = WAVFile.samples(clicks: clicks, duration: duration)
        let band: [Int16] = WAVFile.samples(ofNoise: duration)
        return PartFiles(
            score: try write(
                MIDIFile.bytes(bars: bars, keys: [], rests: Self.rests, secondsPerBeat: secondsPerBeat),
                to: "Parts/Score.mid"
            ),
            drums: try write(WAVFile.bytes(of: drums), to: "Parts/One.wav"),
            band: try write(WAVFile.bytes(of: band), to: "Parts/Two.wav"),
            mix: try write(WAVFile.bytes(of: zip(drums, band).map(+)), to: "Parts/Three.wav")
        )
    }

    /// Writes a MIDI file at 120 beats per minute and an audio file with a click for each stroke.
    ///
    /// - Parameters:
    ///   - name: The name of both files.
    ///   - delay: How much later the clicks come than the strokes, in seconds.
    /// - Returns: The place of the files without their extensions.
    /// - Throws: An error that fails the test.
    func writeSong(_ name: String, lateBy delay: Double) throws -> URL {
        try writeSong(name, lateBy: delay, secondsPerBeat: MIDIFile.secondsPerBeat)
    }

    /// Writes the same files in another tempo.
    func writeSong(_ name: String, lateBy delay: Double, secondsPerBeat: Double) throws -> URL {
        let bars: Int = 8
        let beatCount: Int = 32
        let clicks: [Double] = (0..<beatCount)
            .filter { beat in !Self.rests.contains(beat) }
            .map { beat in Double(beat) * secondsPerBeat + delay }
        let duration: Double = .init(beatCount) * secondsPerBeat + delay
        try write(
            MIDIFile.bytes(bars: bars, keys: [], rests: Self.rests, secondsPerBeat: secondsPerBeat),
            to: "\(name).mid"
        )
        try write(WAVFile.bytes(clicks: clicks, duration: duration), to: "\(name).wav")
        return url.appending(path: name)
    }

    /// Takes a song of 8 bars into a library.
    ///
    /// - Parameters:
    ///   - keys: The keys of the first strokes; the kick takes all others.
    ///   - shelf: The library.
    /// - Returns: The identity of the song.
    /// - Throws: An error that fails the test.
    func importSong(keys: [UInt8], into shelf: SongShelf) async throws -> LibrarySong.ID {
        let bars: Int = 8
        let tray: ImportTray = tray(for: shelf)
        await tray.add([try write(MIDIFile.bytes(bars: bars, keys: keys), to: "Song.mid")])
        let draft: ImportDraft = try #require(tray.ready.first)
        return try #require(try shelf.add(draft, drumMap: tray.drumMap))
    }

    /// Counts the bars of a song after a new start of the app.
    func barCount(of song: LibrarySong.ID) async throws -> Int {
        let store: FileStore = .init(folder: url.appending(path: "Store"))
        let score: Song = try await SongReader.read(
            try store.files(of: song).midi,
            duration: nil,
            drumMap: .generalMIDI,
            record: .new
        )
        return score.practiceBars.count
    }
}
