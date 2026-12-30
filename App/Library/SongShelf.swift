import Foundation
import Observation
import PracticeCore
import SongFolder

/// The songs of the drummer with everything that the app keeps about them.
@Observable
final class SongShelf {
    /// A song whose notes are ready for practicing.
    struct OpenedSong {
        /// The song.
        let song: Song
        /// The changes and the progress of the drummer.
        let record: SongRecord
        /// The files of the song, with the recordings that the app still has to read.
        let files: SongFiles
        /// The song of new files that it shows for the first time, or nothing if it had the same files before.
        let newVersion: Song?
    }

    /// The list of all songs, albums and performances.
    private(set) var library: Library
    /// Counts the changes of the files of each song since the app started.
    ///
    /// Whoever shows something from the files reads it, because the store does not tell about its changes.
    private(set) var fileChanges: [LibrarySong.ID: Int] = [:]

    /// Keeps the songs.
    @ObservationIgnored private let store: any SongStore
    /// The songs with new files since the app opened them last.
    @ObservationIgnored private var nextVersions: [LibrarySong.ID: Song] = [:]

    /// Reads the list of the songs.
    ///
    /// - Parameter store: Keeps the songs.
    /// - Throws: The error of a list that the app cannot read. The app must not replace such a list.
    init(store: any SongStore) throws {
        self.store = store
        library = try store.library() ?? .empty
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
        // What the drummer left alone in the tray can have changed in the library since the tray read it.
        if let replaced: EarlierVersion = draft.replaced, draft.ownDrumMap != replaced.drumMap {
            record.drumMap = draft.ownDrumMap
        }
        // The drummer can have moved the strokes while the files waited.
        let new: Song = reading.after(record.placement).song
        let last: Song? = try earlier.map(store.files).flatMap { files in
            files.midi.hasContent(of: draft.files.midi)
                ? nil
                : try? SongReader.song(
                    in: files.midi,
                    at: record.placement,
                    drumMap: draft.drumMap(or: drumMap)
                )
        }
        if let last: Song {
            record.follow(new, after: last)
        } else {
            // The song has the same strokes as before, or the app cannot read the earlier ones.
            record.move(with: new)
        }
        let summary: SongSummary = .init(of: new.with(edits: record.edits))
        var files: SongFiles = draft.files
        files.album = draft.album
        let id: LibrarySong.ID =
            earlier ?? changed.addSong(files, hasNamesake: draft.earlier != nil, summary: summary)
        changed.update(id, summary: summary)
        let title: String = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !title.isEmpty, title != (earlier == nil ? draft.files.name : draft.replaced?.title) {
            changed.rename(song: id, to: title)
        }
        if changed.artist(ofSong: id) == nil {
            changed.setArtist(draft.tags?.artist, ofSong: id)
        }
        try store.take(draft.files, with: record, for: id)
        fileChanges[id, default: 0] += 1
        // If the app cannot save the list, the song has its new files all the same, and the open one the old ones.
        nextVersions[id] = new
        do {
            try keep(changed)
        } catch {
            if earlier == nil {
                // Nobody would find the files of a song that is not in the list.
                try? store.remove(id)
            }
            throw error
        }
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
                name: song.fileName,
                title: song.title,
                files: try? store.files(of: id),
                fileChanges: fileChanges[id] ?? 0,
                drumMap: record?.drumMap,
                placement: record?.placement ?? .unmeasured
            )
        }
    }

    /// Reads the notes of a song.
    ///
    /// The recordings take much longer. So only their length counts here, as the app remembers it.
    ///
    /// - Parameter id: The identity of the song.
    /// - Returns: The song, ready for practicing.
    /// - Throws: The reason why the app cannot read the files of the song.
    func open(_ id: LibrarySong.ID) async throws -> OpenedSong {
        let next: Song? = nextVersions[id]
        let changeCount: Int? = fileChanges[id]
        let files: SongFiles = try store.files(of: id)
        // The drums alone tell best where the strokes lie, and both recordings start at the same moment.
        if let recording: URL = files.drums ?? files.audio {
            try await place(id, in: recording)
        }
        let record: SongRecord = try record(of: id)
        let song: Song = try await SongReader.read(
            files.midi,
            duration: library.song(id)?.summary.recordingDuration,
            drumMap: record.drumMap ?? library.drumMap,
            record: record
        )
        guard fileChanges[id] == changeCount else {
            // Other files came in meanwhile, and the record belongs to them by now.
            return try await open(id)
        }
        try keepSummary(of: song, for: id)
        // The drummer can have changed the song in the meantime.
        let current: SongRecord = try self.record(of: id)
        // Until here, the song on the screen can have the files before, and what it saves has to move to the new ones.
        let newVersion: Song? = nextVersions[id] == next ? nextVersions.removeValue(forKey: id) : nil
        return OpenedSong(song: song, record: current, files: files, newVersion: newVersion)
    }

    /// Takes note that an opened song does not come on the screen, so the one there can still have the files before.
    func leave(_ opened: OpenedSong, of id: LibrarySong.ID) {
        nextVersions[id] = nextVersions[id] ?? opened.newVersion
    }

    /// Keeps the changes and the progress in a song.
    ///
    /// New files can have come in since the session began. What the drummer changed then moves to its place in them.
    func save(_ session: PracticeSession, of id: LibrarySong.ID) throws {
        var record: SongRecord = session.record
        let next: Song? = nextVersions[id]
        if let next: Song {
            record.follow(next, after: session.song)
        }
        if let stored: SongRecord = try store.record(of: id) {
            // The library changes the drum map also while the song is open.
            record.drumMap = stored.drumMap
            record.folderDrumMap = stored.folderDrumMap
        }
        try store.save(record, of: id)
        try keepSummary(of: next?.with(edits: record.edits) ?? session.song, for: id)
    }

    /// Takes the loops and the place of the drummer into files that came in since the session began, if there are any.
    func carryOver(_ session: PracticeSession, of id: LibrarySong.ID) throws {
        if nextVersions[id] != nil {
            try save(session, of: id)
        }
    }

    /// Finds the files of a song.
    func files(of id: LibrarySong.ID) throws -> SongFiles {
        _ = fileChanges[id]
        return try store.files(of: id)
    }

    /// Takes the names that some files of a song have got.
    ///
    /// - Parameters:
    ///   - names: The new names, by what the files are for the song.
    ///   - known: The names that the files had when somebody found the new ones.
    ///   - id: The identity of the song.
    /// - Throws: The error of a store that is full.
    func take(_ names: [SongPart: String], insteadOf known: FileNames, for id: LibrarySong.ID) async throws {
        let recordedTitle: String? = await tags(of: id).title
        // The drummer can have deleted the song or replaced some of its files in the meantime.
        guard library.song(id) != nil else {
            return
        }
        let old: FileNames = .init(try store.files(of: id).originalNames)
        let valid: [SongPart: String] = names.filter { part, _ in old.byPart[part] == known.byPart[part] }
        let new: FileNames = .init(old.byPart.merging(valid) { _, name in name })
        // The song comes first, because the next look finds the new name only next to the old one.
        try follow(new, after: old, for: id, recordedTitle: recordedTitle)
        try store.save(new, of: id)
        fileChanges[id, default: 0] += 1
    }

    /// Gives a song the new name of its files once none of them has the old one.
    ///
    /// The title goes along if the song has it from the names of its files.
    ///
    /// - Parameters:
    ///   - new: The names of the files now.
    ///   - old: The names of the files until now.
    ///   - id: The identity of the song.
    ///   - recordedTitle: The title that the recording of the song named until now, or nothing.
    /// - Throws: The error of a store that is full.
    func follow(
        _ new: FileNames,
        after old: FileNames,
        for id: LibrarySong.ID,
        recordedTitle: String?
    ) throws {
        guard let song: LibrarySong = library.song(id),
            let name: String = new.newName(ofSong: song.fileName, after: old)
        else {
            return
        }
        let hasOwnTitle: Bool = song.title == recordedTitle
        try change { library in library.renameFiles(of: id, toFree: name, hasOwnTitle: hasOwnTitle) }
    }

    /// Reads the changes and the progress in a song.
    func record(of id: LibrarySong.ID) throws -> SongRecord {
        try store.record(of: id) ?? .new
    }

    /// Changes what the app keeps about a song besides its files.
    func change(_ id: LibrarySong.ID, _ change: (inout SongRecord) -> Void) throws {
        var record: SongRecord = try record(of: id)
        change(&record)
        try store.save(record, of: id)
    }

    /// Reads a picture that the drummer gave to an album or a song.
    func picture(_ id: UUID) throws -> Data { try store.picture(id) }

    /// Gives an album or a song a picture, or takes the present one away.
    ///
    /// - Parameters:
    ///   - file: The file of the picture, or nothing for none.
    ///   - owner: The album or the song.
    /// - Returns: The name of the picture in the library, or nothing if there is none now.
    /// - Throws: The error of a store that is full.
    @discardableResult
    func setPicture(_ file: Data?, of owner: CoverOwner) throws -> UUID? {
        let picture: UUID? = file.map { _ in UUID() }
        var changed: Library = library
        changed.setPicture(picture, of: owner)
        // The drummer can have deleted the album or the song while the app read the picture.
        guard changed != library else {
            return nil
        }
        if let file: Data, let picture: UUID {
            try store.save(picture: file, as: picture)
        }
        do {
            try keep(changed)
        } catch {
            if let picture: UUID {
                try? store.removePicture(picture)
            }
            throw error
        }
        return picture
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
    func hasDrumRecording(_ id: LibrarySong.ID) -> Bool { (try? files(of: id))?.drums != nil }

    /// Deletes the recording of the drums, for a song whose other recording has them in it.
    func removeDrumRecording(of id: LibrarySong.ID) throws {
        try store.removeDrums(of: id)
        fileChanges[id, default: 0] += 1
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
        let changeCount: Int? = fileChanges[id]
        let reading: SongReading = try await SongReader.read(
            try store.files(of: id).midi,
            recording: try await RecordingAnalysis.listen(to: audio).analysis,
            drumMap: last.drumMap ?? library.drumMap,
            after: last.placement
        )
        guard fileChanges[id] == changeCount else {
            // The place belongs to files that the song no longer has.
            return
        }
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

    /// Keeps a changed list and deletes the pictures that nothing in it uses any more.
    private func keep(_ changed: Library) throws {
        let unused: Set<UUID> = library.pictures.subtracting(changed.pictures)
        try store.save(library: changed)
        library = changed
        for picture: UUID in unused {
            // A picture that stays behind takes some room, but nobody sees it.
            try? store.removePicture(picture)
        }
    }
}
