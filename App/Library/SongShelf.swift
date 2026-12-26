import Foundation
import Observation
import PracticeCore

/// The songs of the drummer with everything that the app keeps about them.
@Observable
final class SongShelf {
    /// A song that is ready for practicing.
    struct OpenedSong {
        /// The song.
        let song: Song
        /// The changes and the progress of the drummer.
        let record: SongRecord
        /// The samples of the band and of the drums.
        let recordings: SongRecordings
    }

    /// The list of all songs, albums and performances.
    private(set) var library: Library

    /// Keeps the songs.
    @ObservationIgnored private let store: any SongStore

    /// Reads the list of the songs.
    ///
    /// - Parameter store: Keeps the songs.
    /// - Throws: The error of a list that the app cannot read. The app must not replace such a list.
    init(store: any SongStore) throws {
        self.store = store
        library = try store.library() ?? .empty
    }

    /// Tells whether two files have the same content.
    private static func isEqual(_ first: URL, _ second: URL) -> Bool {
        FileManager.default.contentsEqual(
            atPath: first.path(percentEncoded: false),
            andPath: second.path(percentEncoded: false)
        )
    }

    /// Takes a song out of a tray into the library.
    ///
    /// - Parameters:
    ///   - draft: The song; the library gets copies of its files.
    ///   - drumMap: The drum of each key, which from now on holds for the whole library.
    /// - Returns: The identity of the song, or nothing if the app could not read its files.
    /// - Throws: The error of a store that is full.
    func add(_ draft: ImportDraft, drumMap: DrumMap) throws -> LibrarySong.ID? {
        guard let reading: SongReading = draft.reading else {
            return nil
        }
        var changed: Library = library
        changed.drumMap = drumMap
        let earlier: LibrarySong.ID? = draft.replaced.flatMap { song in library.song(song.id) }?.id
        // A new export of a song keeps the changes and the progress of the drummer.
        var record: SongRecord = try earlier.flatMap(store.record) ?? .new
        if record.drumMap != nil {
            record.drumMap = draft.ownDrumMap
        }
        if let midi: URL = try earlier.map(store.files)?.midi, Self.isEqual(midi, draft.files.midi) {
            record.move(with: reading.song)
        } else {
            record.replaceFile(with: reading.song)
        }
        let summary: SongSummary = .init(of: reading.song.with(edits: record.edits))
        let id: LibrarySong.ID = earlier ?? changed.addSong(draft.files, summary: summary)
        changed.update(id, summary: summary)
        let title: String = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !title.isEmpty, earlier != nil || title != draft.files.name {
            changed.rename(song: id, to: title)
        }
        try store.take(draft.files, for: id)
        try store.save(record, of: id)
        try keep(changed)
        return id
    }

    /// Finds the song that new files are a later version of, or returns nothing if they are a new song.
    ///
    /// Files that come without an album also find a song that the drummer has moved into an album.
    ///
    /// - Parameters:
    ///   - name: The common name of the files, without their extensions.
    ///   - album: The name of the folder that the files came in, or nothing.
    /// - Returns: The song in the library, or nothing.
    func earlierVersion(named name: String, in album: String?) -> EarlierVersion? {
        let songs: [LibrarySong] =
            album.map(library.songs(inAlbumNamed:)) ?? library.singles + library.songs
        return songs.first { song in PartName.areOfSameSong(song.fileName, name) }
            .flatMap { song in earlierVersion(of: song.id) }
    }

    /// Finds out what a new version of a song has to know about the song.
    ///
    /// - Parameter id: The identity of the song.
    /// - Returns: The facts, or nothing if there is no such song.
    func earlierVersion(of id: LibrarySong.ID) -> EarlierVersion? {
        library.song(id).map { song in
            let record: SongRecord? = try? store.record(of: id)
            return EarlierVersion(
                id: id,
                title: song.title,
                files: try? store.files(of: id),
                drumMap: record?.drumMap,
                placement: record?.placement ?? .unmeasured
            )
        }
    }

    /// Reads a song and its recording.
    ///
    /// - Parameter id: The identity of the song.
    /// - Returns: The song, ready for practicing.
    /// - Throws: The reason why the app cannot read the files of the song.
    func open(_ id: LibrarySong.ID) async throws -> OpenedSong {
        let files: SongFiles = try store.files(of: id)
        // The drums alone tell best where the strokes lie, and both recordings start at the same moment.
        if let recording: URL = files.drums ?? files.audio {
            try await place(id, in: recording)
        }
        let record: SongRecord = try record(of: id)
        let recordings: SongRecordings = try await .read(from: files)
        let song: Song = try await SongReader.read(
            files.midi,
            duration: recordings.duration,
            drumMap: record.drumMap ?? library.drumMap,
            record: record
        )
        try keepSummary(of: song, for: id)
        return OpenedSong(song: song, record: record, recordings: recordings)
    }

    /// Keeps the changes and the progress in a song.
    func save(_ session: PracticeSession, of id: LibrarySong.ID) throws {
        try store.save(session.record, of: id)
        try keepSummary(of: session.song, for: id)
    }

    /// Finds the files of a song.
    func files(of id: LibrarySong.ID) throws -> SongFiles { try store.files(of: id) }

    /// Reads the changes and the progress in a song.
    func record(of id: LibrarySong.ID) throws -> SongRecord {
        try store.record(of: id) ?? .new
    }

    /// Lets a song use a drum map of its own, or the one for all songs again.
    func setDrumMap(_ map: DrumMap?, of id: LibrarySong.ID) throws {
        var record: SongRecord = try record(of: id)
        record.drumMap = map
        try store.save(record, of: id)
    }

    /// Counts the strokes on each key in the MIDI file of a song.
    func strokes(of id: LibrarySong.ID) async throws -> [UInt8: Int] {
        let song: Song = try await SongReader.read(
            try store.files(of: id).midi,
            duration: nil,
            drumMap: try record(of: id).drumMap ?? library.drumMap,
            record: .new
        )
        return song.score.source.keys
    }

    /// Draws the cover of a song from its notes.
    func cover(of id: LibrarySong.ID) async throws -> SongCover {
        try await SongReader.cover(
            of: try store.files(of: id).midi,
            drumMap: try record(of: id).drumMap ?? library.drumMap
        )
    }

    /// Changes titles, albums and playlists.
    func change(_ change: (inout Library) -> Void) throws {
        var changed: Library = library
        change(&changed)
        if changed != library {
            try keep(changed)
        }
    }

    /// Gives an album another name.
    ///
    /// - Throws: `LibraryError.usedName` if another album has the name, because a folder finds its album by the name.
    func rename(_ album: Album.ID, to name: String) throws {
        guard !library.albums.contains(where: { other in other.id != album && other.name == name }) else {
            throw LibraryError.usedName(name)
        }
        try change { library in library.rename(album: album, to: name) }
    }

    /// Tells whether the drums of a song have a recording of their own.
    func hasDrumRecording(_ id: LibrarySong.ID) -> Bool { (try? store.files(of: id))?.drums != nil }

    /// Deletes the recording of the drums, for a song whose other recording has them in it.
    func removeDrumRecording(of id: LibrarySong.ID) throws {
        try store.removeDrums(of: id)
    }

    /// Deletes a song with its files.
    func remove(_ id: LibrarySong.ID) throws {
        var changed: Library = library
        changed.remove(song: id)
        try keep(changed)
        try store.remove(id)
    }

    /// Finds the place of a MIDI file in the recording if nobody has looked for it yet.
    ///
    /// Older versions of the app started each song with its MIDI file.
    private func place(_ id: LibrarySong.ID, in audio: URL) async throws {
        let last: SongRecord = try record(of: id)
        guard last.placement.source == .unmeasured else {
            return
        }
        let reading: SongReading = try await SongReader.read(
            try store.files(of: id).midi,
            recording: try await .listen(to: audio),
            drumMap: last.drumMap ?? library.drumMap,
            after: last.placement
        )
        // The drummer can have changed the song in the meantime.
        var record: SongRecord = try record(of: id)
        record.move(with: reading.song)
        try store.save(record, of: id)
    }

    /// Keeps what the list shows about a song.
    private func keepSummary(of song: Song, for id: LibrarySong.ID) throws {
        let summary: SongSummary = .init(of: song)
        guard library.song(id)?.summary != summary else {
            return
        }
        var changed: Library = library
        changed.update(id, summary: summary)
        try keep(changed)
    }

    /// Keeps a changed list.
    private func keep(_ changed: Library) throws {
        try store.save(library: changed)
        library = changed
    }
}
