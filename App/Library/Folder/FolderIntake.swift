import Foundation
import PracticeCore
import SongFolder

/// Brings single files from the folder of the app into the library and remembers what it took.
final class FolderIntake {
    /// The library.
    let shelf: SongShelf
    /// Keeps what the library took.
    private let store: any FolderStore
    /// The practice of the drummer, which goes first.
    weak var stage: (any FolderStage)?
    /// What the library took.
    private(set) var memory: FolderMemory
    /// Tells whether the store has all that the library took.
    private var isMemorySaved: Bool = true
    /// What the app heard in the recordings whose names do not say which song they belong to.
    var heard: [Comparison: RecordingFacts] = [:]
    /// What the recordings of a song have in common if their names do not say what each one holds.
    var compared: [SongGroup: HeardRecordings] = [:]
    /// The songs that the app found by listening.
    var matches: [SongChange] = []
    /// What the drummer decided about files that the app cannot place for sure.
    var decisions: [SongChange] = []
    /// Tells whether the library knows the names that the files in the folder have now.
    var hasNames: Bool = false
    /// The last plan with the question that it answers.
    private var lastPlan: (question: FolderQuestion, plan: FolderPlan)?

    /// The songs of the library.
    var songIDs: Set<LibrarySong.ID> { Set(shelf.library.songs.map(\.id)) }

    /// Gets ready for a folder.
    ///
    /// - Parameters:
    ///   - shelf: The library.
    ///   - store: Keeps what the library took.
    ///   - stage: The practice of the drummer, which goes first.
    /// - Throws: The error of a stored memory that the app cannot read. The app must not replace it.
    init(for shelf: SongShelf, store: any FolderStore, stage: any FolderStage) throws {
        self.shelf = shelf
        self.store = store
        self.stage = stage
        memory = try store.folderMemory() ?? FolderMemory()
    }

    /// Finds the first of some files that the app cannot read, and says why.
    private static func damage(in files: [SongPart: URL]) async -> (part: SongPart, reason: String)? {
        for (part, file): (SongPart, URL) in files {
            do {
                switch part {
                case .band, .drums:
                    try await AudioFileReader.check(file)

                case .score:
                    _ = try await SongReader.read(
                        file,
                        recording: nil,
                        drumMap: .generalMIDI,
                        after: .unmeasured
                    )
                }
            } catch {
                return (part, ErrorWords.text(for: error))
            }
        }
        return nil
    }

    /// Says what the library should take now.
    ///
    /// Each step of the work asks for it, but the answer changes only with the folder, the library or a decision.
    func plan(for look: FolderLook) -> FolderPlan {
        let question: FolderQuestion = .init(
            files: look.files,
            memory: memory,
            songs: songIDs,
            decisions: decisions,
            matches: matches
        )
        if let lastPlan: (question: FolderQuestion, plan: FolderPlan), lastPlan.question == question {
            return lastPlan.plan
        }
        let plan: FolderPlan = question.answer()
        lastPlan = (question, plan)
        return plan
    }

    /// Waits until no song plays, because new files would stop it.
    func waitForPause() async {
        await stage?.waitForPause()
    }

    /// Takes the new files of a song.
    ///
    /// - Parameters:
    ///   - change: The files.
    ///   - look: The content of the folder.
    /// - Throws: `FolderError.changed` if one of the files is new again, or the error of the system.
    func take(_ change: SongChange, of look: FolderLook) async throws {
        let known: [SongChange] = decisions
        let folders: [String] = change.files.values.first?.place.folders ?? []
        let map: DrumMap? = change.song == nil ? try await drumMap(around: folders, of: look) : nil
        let parts: [SongPart] = .init(change.files.keys)
        try await look.withCopies(of: parts.compactMap { part in change.files[part] }) { copies in
            let files: [SongPart: URL] = .init(uniqueKeysWithValues: zip(parts, copies))
            try await take(files, for: change, of: look, with: map, following: known)
        }
    }

    /// Leaves a song that the drummer has deleted out until its files change again.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - look: The content of the folder, or nothing if the app has not seen the folder yet.
    /// - Throws: The error of a store that is full.
    func leaveOut(_ song: LibrarySong.ID, in look: FolderLook?) throws {
        var changed: FolderMemory = memory
        if let look: FolderLook {
            changed.skip(song, in: look.files, for: songIDs)
        } else {
            changed.skip(song)
        }
        try keep(changed)
    }

    /// Remembers which files a song leaves to better ones, unless the drummer has moved files in the meantime.
    ///
    /// - Parameters:
    ///   - plan: The last comparison of the folder with the library.
    ///   - look: The content of the folder.
    /// - Throws: The error of a store that is full.
    func leaveNeedlessFiles(in plan: FolderPlan, of look: FolderLook) throws {
        var changed: FolderMemory = memory
        _ = changed.follow(look.files, for: songIDs)
        guard changed == memory else {
            return
        }
        changed.remember(needlessFilesIn: plan)
        if changed != memory {
            try keep(changed)
        }
    }

    /// Forgets the files of all songs that are not in the library, so that they come in again.
    func forgetMissingSongs() throws {
        var changed: FolderMemory = memory
        changed.forgetFiles(besidesThoseOf: songIDs)
        try keep(changed)
    }

    /// Finds the songs from the folder with keys that no drum map knows, because nobody was asked about them.
    func songsWithUnknownKeys() async -> [LibrarySong] {
        var songs: [LibrarySong] = []
        for song: LibrarySong in shelf.library.songs where memory.songs(below: []).contains(song.id) {
            let ownMap: DrumMap? = try? shelf.record(of: song.id).drumMap
            let map: DrumMap = ownMap ?? shelf.library.drumMap
            // A song that the app cannot read tells its reason when the drummer opens it.
            let keys: [UInt8: Int] = (try? await shelf.strokes(of: song.id)) ?? [:]
            if keys.keys.contains(where: { key in map.instruments[key] == nil }) {
                songs.append(song)
            }
        }
        return songs
    }

    /// Takes copies of the new files of a song.
    ///
    /// - Parameters:
    ///   - files: The copies.
    ///   - change: The files in the folder.
    ///   - look: The content of the folder.
    ///   - map: The drum map of the folder of a new song, or nothing for that of all songs.
    ///   - known: The decisions of the drummer that the change already follows.
    /// - Throws: `FolderError.changed` if the drummer has decided otherwise since, or the error of the system.
    private func take(
        _ files: [SongPart: URL],
        for change: SongChange,
        of look: FolderLook,
        with map: DrumMap?,
        following known: [SongChange]
    ) async throws {
        if let damage: (part: SongPart, reason: String) = await Self.damage(in: files) {
            try refuse(change, for: damage.part, because: damage.reason)
            return
        }
        guard let draft: ImportDraft = await draft(for: change, files: files) else {
            try skip(change, of: look)
            return
        }
        await draft.read(with: map ?? shelf.library.drumMap, by: RecordingEar())
        guard knowsSong(of: change) else {
            // The other files of the song went with it, so a failure says nothing about the new ones.
            try skip(change, of: look)
            return
        }
        if case .failed(let reason) = draft.state {
            // Each file starts well, so the recording that the app listened to ends early.
            try refuse(change, for: files[.drums] == nil ? .band : .drums, because: reason)
            return
        }
        let spot: Spot? = await spot(for: draft, after: change)
        let title: String? = await recordedTitle(of: draft.replaced)
        await waitForPause()
        while shelf.isOutdated(draft) {
            // The drummer has replaced files of the song by hand in the meantime.
            shelf.renew(draft)
            await draft.read(with: map ?? shelf.library.drumMap, by: RecordingEar())
            await waitForPause()
        }
        if decisions.contains(where: { decision in !known.contains(decision) && decision.excludes(change) }) {
            // What the drummer chooses goes before what the app found, and the next look takes it.
            throw FolderError.changed
        }
        let isNew: Bool = change.song == nil && draft.earlier == nil
        if isNew, importedSong(named: change.name, in: draft.album) != nil {
            // The drummer has added the song by hand in the meantime.
            try await take(files, for: change, of: look, with: map, following: known)
            return
        }
        let earlier: FolderMemory = memory
        guard let song: LibrarySong.ID = try add(draft, for: change, at: spot, after: title) else {
            try skip(change, of: look)
            return
        }
        try await follow(song, with: change, since: earlier)
        if let map: DrumMap {
            try give(map, to: song)
        }
        await stage?.refresh([song], news: "New version")
    }

    /// Prepares the new files of a song for the library, or returns nothing if they do not make a song.
    private func draft(for change: SongChange, files: [SongPart: URL]) async -> ImportDraft? {
        if let song: LibrarySong.ID = change.song {
            guard let earlier: EarlierVersion = shelf.earlierVersion(of: song),
                let score: URL = files[.score] ?? earlier.files?.midi
            else {
                return nil
            }
            return ImportDraft(
                files: SongFiles(
                    name: change.name,
                    album: nil,
                    midi: score,
                    audio: files[.band],
                    drums: files[.drums]
                ),
                earlier: earlier
            )
        }
        guard let score: URL = files[.score] else {
            return nil
        }
        var album: String? = change.album
        if album == nil, let recording: URL = files[.band] ?? files[.drums] {
            // At the top of the folder, only the recording can tell the album.
            album = await SongTags.read(from: recording).album
        }
        return ImportDraft(
            files: SongFiles(
                name: change.name,
                album: album,
                midi: score,
                audio: files[.band],
                drums: files[.drums]
            ),
            earlier: importedSong(named: change.name, in: album)
        )
    }

    /// Finds a song with the name that did not come from the folder, because the drummer has imported it by hand.
    private func importedSong(named name: String, in album: String?) -> EarlierVersion? {
        let library: Library = shelf.library
        let known: Set<LibrarySong.ID> = memory.songs(below: [])
        // A song in another album is another one, also if the new files belong to none.
        let neighbors: [LibrarySong] = album.map(library.songs(inAlbumNamed:)) ?? []
        return (neighbors + library.singles)
            .first { song in !known.contains(song.id) && PartName.areOfSameSong(song.fileName, name) }
            .flatMap { song in shelf.earlierVersion(of: song.id) }
    }

    /// Puts a song that the app has read into the library.
    ///
    /// - Parameters:
    ///   - draft: What the app has read.
    ///   - change: The files.
    ///   - spot: Where the song belongs now, or nothing if it stays where it is.
    ///   - recordedTitle: The title that the recording of the song named until now, or nothing.
    /// - Returns: The song, or nothing if the drummer has deleted it in the meantime.
    /// - Throws: The error of a store that is full.
    private func add(
        _ draft: ImportDraft,
        for change: SongChange,
        at spot: Spot?,
        after recordedTitle: String?
    ) throws -> LibrarySong.ID? {
        let earlier: SongFiles? = draft.replaced.flatMap { song in try? shelf.files(of: song.id) }
        guard change.song.map({ song in shelf.library.song(song) != nil }) ?? true,
            let song: LibrarySong.ID = try shelf.add(draft, drumMap: shelf.library.drumMap)
        else {
            return nil
        }
        if let spot: Spot {
            try move(song, to: spot, isNew: change.song == nil)
        }
        if let earlier: SongFiles {
            try followNames(of: song, after: FileNames(earlier.originalNames), recordedTitle: recordedTitle)
        }
        var changed: FolderMemory = memory
        changed.remember(change, of: song)
        try keep(changed)
        return song
    }

    /// Remembers the new files of a song that the drummer has deleted while the app read them.
    private func skip(_ change: SongChange, of look: FolderLook) throws {
        if let song: LibrarySong.ID = change.song {
            var changed: FolderMemory = memory
            changed.skip(change, of: song, in: look.files, for: songIDs)
            try keep(changed)
        }
    }

    /// Remembers that the app cannot read a file.
    private func refuse(_ change: SongChange, for part: SongPart, because reason: String) throws {
        giveUp([change.files[part]].compactMap(\.self), because: reason)
        var changed: FolderMemory = memory
        changed.refuse(change, for: part)
        try keep(changed)
    }

    /// Keeps what the library took, now and for the next start.
    func keep(_ changed: FolderMemory) throws {
        memory = changed
        isMemorySaved = false
        try store.save(folderMemory: changed)
        isMemorySaved = true
    }

    /// Saves what the library took if that failed before, such as on a full iPhone.
    ///
    /// Without it, the next start of the app would take the same files as new songs.
    func saveUnsavedMemory() throws {
        if !isMemorySaved {
            try keep(memory)
        }
    }
}
