import Foundation
import PracticeCore

/// The drum maps of all songs and of a single one.
extension AppModel {
    /// Changes the drum map for all songs without a map of their own.
    func setDrumMap(_ map: DrumMap) async {
        changeLibrary { library in library.drumMap = map }
        await reopen()
    }

    /// Lets a song use a drum map of its own, or the one for all songs again.
    func setDrumMap(_ map: DrumMap?, of song: LibrarySong.ID) async {
        await changeDrumMap(of: song) { shelf in try shelf.setDrumMap(map, of: song) }
    }

    /// Gives a key another drum in the drum map of a song.
    func setDrum(_ drum: DrumInstrument?, toKey key: UInt8, of song: LibrarySong.ID) async {
        await changeDrumMap(of: song) { shelf in try shelf.setDrum(drum, toKey: key, of: song) }
    }

    /// Changes the drum map of a song, and opens the song again if it is open.
    private func changeDrumMap(of song: LibrarySong.ID, _ change: (SongShelf) throws -> Void) async {
        let open: PracticeModel? = settings.openSong == song ? practice : nil
        // The song goes on from here, so the library must know the place before it gets the other drum map.
        open?.stop()
        do {
            if let shelf: SongShelf {
                try change(shelf)
            }
            open?.retire()
        } catch {
            problem = Problem(title: "The drum map could not be saved", error: error)
        }
        if open != nil {
            await reopen()
        }
    }

    /// Returns the drum map of a song, or nothing if the song uses the one for all songs.
    func drumMap(of song: LibrarySong.ID) -> DrumMap? {
        try? shelf?.record(of: song).drumMap
    }

    /// Reads a drum map from a file, or tells why that did not work.
    func readDrumMap(_ file: URL) async -> DrumMap? {
        let temporary: URL = .temporaryDirectory
        let folder: URL = temporary.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        let harvest: FileCollector.Harvest = await FileCollector(folder: folder).collect([file])
        do {
            if let failure: FileCollector.Failure = harvest.failures.first {
                throw failure.error
            }
            return try harvest.files.first?.drumMap()
        } catch {
            problem = Problem(title: "The drum map could not be read", error: error)
            return nil
        }
    }

    /// Counts the strokes on each key of a song, or tells why that did not work.
    func strokes(of song: LibrarySong.ID) async -> [UInt8: Int] {
        do {
            return try await shelf?.strokes(of: song) ?? [:]
        } catch {
            problem = Problem(title: "The song could not be read", error: error)
            return [:]
        }
    }
}
