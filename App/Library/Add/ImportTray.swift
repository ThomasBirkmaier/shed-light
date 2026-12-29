import Foundation
import Observation
import PracticeCore
import SongFolder

/// Collects the files of new songs, or of a new version of a song, until the drummer takes them into the library.
@Observable
final class ImportTray {
    /// Tells which files the app takes, after others came.
    private static let kindsNote: String =
        "The app can use audio files, MIDI files and drum maps from Addictive Drums 2."

    /// The songs that wait, in the order of their albums and names.
    private(set) var drafts: [ImportDraft] = []
    /// The audio files that belong to no song.
    private(set) var leftovers: [ImportFile] = []
    /// Why some of the last files did not come in.
    private(set) var problems: [String] = []
    /// The name of the drum map that came with the files, or nothing if none did.
    private(set) var drumMapName: String?

    /// The song that the files are a new version of, or nothing if they can be any songs.
    let replacedSong: EarlierVersion?

    /// The library that the songs are for.
    @ObservationIgnored private let shelf: SongShelf
    /// The folder for the copies of the files.
    @ObservationIgnored private let folder: URL
    /// Reads the open song again after the library got another drum map.
    @ObservationIgnored private let drumMapChanged: () async -> Void
    /// All files so far.
    @ObservationIgnored private var pile: ImportPile = .init()
    /// The recordings that the app should still compare with each other.
    @ObservationIgnored private var questions: [SoundQuestion] = []
    /// Listens to the recordings.
    @ObservationIgnored private var ear: RecordingEar = .init()
    /// How often the files of each song in the library had changed when the ear was new.
    @ObservationIgnored private var heardChanges: [LibrarySong.ID: Int]
    /// The drums that the drummer gave to keys here, or nothing for a key without a drum.
    private var assignments: [UInt8: DrumInstrument?] = [:]
    /// The work on the files.
    private let jobs: JobQueue = .init()

    /// The drum of each key: that of the library, which can change at any time, with the choices of the drummer here.
    var drumMap: DrumMap {
        assignments.reduce(shelf.library.drumMap) { map, choice in
            map.assigning(choice.value, toKey: choice.key)
        }
    }
    /// The songs that the app can take into the library, those of an album in the order of their tracks.
    var ready: [ImportDraft] {
        let places: [(track: Int, index: Int)] = drafts.enumerated()
            .filter { _, draft in draft.reading != nil && draft.isNew }
            .map { index, draft in (draft.tags?.track ?? .max, index) }
        return places.sorted(by: <).map { place in drafts[place.index] }
    }
    /// The keys without a drum in the songs that wait, with the number of strokes on them.
    ///
    /// A key stays here after the drummer gave it a drum, so that a mistake can be put right.
    var unknownKeys: [UInt8: Int] {
        drafts.reduce(into: [:]) { keys, draft in keys.merge(draft.unknownKeys, uniquingKeysWith: +) }
    }
    /// Tells whether the library got other files for a song that is ready, so that the app has to read it again.
    var isOutdated: Bool { ready.contains(where: shelf.isOutdated) }
    /// Tells whether the app still works on files, so that something can change.
    var isBusy: Bool { jobs.isBusy }

    /// The song that all files are a new version of, before it gets the first one.
    private var unchangedSong: ImportDraft? {
        replacedSong?.files.map { files in
            let score: SongFiles = .init(
                name: files.name,
                album: nil,
                midi: files.midi,
                audio: nil,
                drums: nil
            )
            return ImportDraft(files: score, earlier: replacedSong)
        }
    }

    /// Creates an empty tray.
    ///
    /// - Parameters:
    ///   - shelf: The library that the songs are for.
    ///   - song: The song that the files are a new version of, or nothing if they can be any songs.
    ///   - folder: A folder for the copies of the files; the tray creates it and deletes it at its end.
    ///   - drumMapChanged: Reads the open song again after the library got another drum map.
    init(
        for shelf: SongShelf,
        replacing song: LibrarySong.ID?,
        folder: URL,
        drumMapChanged: @escaping () async -> Void
    ) {
        self.shelf = shelf
        heardChanges = shelf.fileChanges
        replacedSong = song.flatMap(shelf.earlierVersion)
        self.folder = folder
        self.drumMapChanged = drumMapChanged
    }

    /// Takes files and the content of folders, for which the app finds out what they hold.
    func add(_ urls: [URL]) async {
        await copy(urls) { [self] files in
            if replacedSong == nil {
                pile.add(files)
            } else {
                pile.add(files, for: drafts.first.map(chosenSong))
            }
        }
    }

    /// Takes a file for a part of a song, whatever its name says.
    ///
    /// - Parameters:
    ///   - url: The place of the file.
    ///   - part: The part.
    ///   - draft: The song, or nothing for the one that all files are a new version of.
    func add(_ url: URL, as part: SongPart, for draft: ImportDraft?) async {
        await copy([url]) { [self] files in
            // The song can have other files by now.
            let current: ImportDraft? =
                replacedSong == nil
                ? drafts.first { other in other.origin == draft?.origin } : drafts.first ?? unchangedSong
            guard let file: ImportFile = files.first, let song: ImportDraft = current else {
                pile.add(files)
                return
            }
            pile.add(file.url, as: part, of: chosenSong(song), besides: others(than: song))
        }
    }

    /// Copies files and the content of folders, which can come one after the other, and reads the songs then.
    private func copy(_ urls: [URL], take: @escaping ([ImportFile]) -> Void) async {
        // Files that the system hands over one by one belong together, so each keeps its message.
        if !isBusy {
            problems = []
        }
        await jobs.run { [self] in
            let harvest: FileCollector.Harvest = await FileCollector(folder: folder).collect(urls)
            problems += harvest.failures.map { failure in
                "“\(failure.name)” could not be added. \(ErrorWords.text(for: failure.error))"
            }
            if harvest.files.isEmpty, harvest.failures.isEmpty, !problems.contains(Self.kindsNote) {
                problems += [Self.kindsNote]
            }
            await takeDrumMap(from: harvest.files)
            take(harvest.files.filter { file in file.kind != .drumMap })
            sortFiles()
            await read()
        }
    }

    /// Returns the drum of an unknown key, or nothing as long as it has none in one of the songs that ask for it.
    func instrument(forKey key: UInt8) -> DrumInstrument? {
        let asking: [ImportDraft] = drafts.filter { draft in draft.unknownKeys[key] != nil }
        let known: [DrumInstrument] = asking.compactMap { draft in
            draft.drumMap(or: drumMap).instruments[key]
        }
        return known.count == asking.count ? known.first : nil
    }

    /// Gives an unknown key another drum, or none, in all songs that ask for it.
    func assign(_ instrument: DrumInstrument?, toKey key: UInt8) async {
        let asking: [ImportDraft] = drafts.filter { draft in draft.unknownKeys[key] != nil }
        if asking.contains(where: { draft in !draft.usesOwnDrumMap }) {
            assignments[key] = .some(instrument)
        }
        for draft: ImportDraft in asking where draft.usesOwnDrumMap {
            draft.assign(instrument, toKey: key)
        }
        await jobs.run(read)
    }

    /// Forgets a song that is in the library now.
    func drop(_ draft: ImportDraft) {
        if replacedSong == nil {
            pile.drop(draft.origin, with: draft.files)
        } else {
            pile = .init()
        }
        drafts.removeAll { other in other.id == draft.id }
    }

    /// Takes a song out of the tray; its audio file may belong to another MIDI file then.
    func remove(_ draft: ImportDraft) async {
        await jobs.run { [self] in
            drop(draft)
            sortFiles()
            await read()
        }
    }

    /// Reads the songs again after the library got other files for some of them.
    func update() async {
        await jobs.run { [self] in
            for draft: ImportDraft in ready where shelf.isOutdated(draft) {
                shelf.renew(draft)
            }
            await read()
        }
    }

    /// Lets the files of a song take the place of those in the library, or makes a song of their own of them.
    func setReplacesEarlier(_ replacesEarlier: Bool, for draft: ImportDraft) async {
        draft.replacesEarlier = replacesEarlier
        await jobs.run(read)
    }

    /// Returns the recordings among which the drummer can choose the song and its drums.
    func recordings(for draft: ImportDraft) -> [ImportFile] {
        pile.recordings(in: draft.files.album, besides: others(than: draft))
    }

    /// Returns the files of the other songs.
    private func others(than draft: ImportDraft) -> [SongFiles] {
        drafts.filter { other in other.id != draft.id }.map(\.files)
    }

    /// Returns a song with its files as they are now, which nothing but the drummer changes from here on.
    private func chosenSong(_ draft: ImportDraft) -> ChosenSong {
        let known: ChosenSong? = pile.songs.first { song in song.origin == draft.origin }
        return ChosenSong(
            origin: draft.origin,
            earlier: draft.earlier,
            files: draft.files,
            refused: known?.refused ?? []
        )
    }

    /// Lets the drummer say which recording holds a part of a song.
    ///
    /// Two recordings can change their places.
    ///
    /// - Parameters:
    ///   - recording: The recording, or nothing if none of the new ones should have this part.
    ///   - part: The part.
    ///   - draft: The song.
    func choose(_ recording: ImportFile?, as part: RecordingPart, for draft: ImportDraft) async {
        await jobs.run { [self] in
            let song: ChosenSong = chosenSong(draft)
            pile.choose(recording?.url, as: part, of: song, besides: others(than: draft))
            sortFiles()
            await read()
        }
    }

    /// Uses the last drum map among new files for the library, at once and also without a song.
    private func takeDrumMap(from new: [ImportFile]) async {
        guard let file: ImportFile = new.last(where: { file in file.kind == .drumMap }) else {
            return
        }
        do {
            let map: DrumMap = try file.drumMap()
            try shelf.change { library in library.drumMap = map }
            assignments = [:]
            drumMapName = file.name
            await drumMapChanged()
        } catch {
            problems += [ErrorWords.text(for: error)]
        }
    }

    /// Sorts all files into songs and keeps what the drummer has entered for them, and their order.
    private func sortFiles() {
        let sorter: ImportSorter =
            if let song: EarlierVersion = replacedSong {
                ImportSorter(pile, for: song)
            } else {
                ImportSorter(pile, for: shelf)
            }
        leftovers = sorter.leftovers
        questions = sorter.hearing.questions
        let new: [ImportDraft] = sorter.drafts.map { draft in
            if let same: ImportDraft = drafts.first(where: { old in old.files == draft.files }) {
                return same
            }
            if let old: ImportDraft = draft.predecessor(among: drafts) {
                draft.takeEntries(of: old)
            }
            return draft
        }
        let places: [(place: Int, index: Int)] = new.enumerated().map { index, draft in
            let old: ImportDraft? = drafts.first { old in old === draft } ?? draft.predecessor(among: drafts)
            return (drafts.firstIndex { other in other === old } ?? drafts.count, index)
        }
        drafts = places.sorted(by: <).map { place in new[place.index] }
    }

    /// Reads all songs one after the other, because each recording needs much memory.
    private func read() async {
        if heardChanges != shelf.fileChanges {
            // A recording in the library can sound different now, although it is at the same place.
            heardChanges = shelf.fileChanges
            ear = RecordingEar()
        }
        // An answer can show which files belong together, so that there are other questions.
        while let question: SoundQuestion = questions.first {
            let song: ImportDraft? = drafts.first { draft in draft.files.midi == question.score }
            let map: DrumMap = song?.drumMap(or: drumMap) ?? drumMap
            pile.note(await .listen(for: question, drumMap: map, by: ear))
            sortFiles()
        }
        for draft: ImportDraft in drafts {
            await draft.read(with: drumMap, by: ear)
            await draft.findDrumsInSong(by: ear)
        }
    }

    deinit {
        // The system empties the folder for temporary files at some time anyway.
        try? FileManager.default.removeItem(at: folder)
    }
}
