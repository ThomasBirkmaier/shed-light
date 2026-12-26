import Foundation
import Observation
import PracticeCore
import SongFolder

/// Collects the files of new songs, or of a new version of a song, until the drummer takes them into the library.
@Observable
final class ImportTray {
    /// Tells which files the app takes, after others came.
    private static let kindsNote: String =
        "The app can use audio files, MIDI files and drum maps of Addictive Drums 2."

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
    @ObservationIgnored private var files: [ImportFile] = []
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
            .filter { _, draft in draft.reading != nil }
            .map { index, draft in (draft.tags?.track ?? .max, index) }
        return places.sorted(by: <).map { place in drafts[place.index] }
    }
    /// The keys without a drum in the songs that wait, with the number of strokes on them.
    ///
    /// A key stays here after the drummer gave it a drum, so that a mistake can be put right.
    var unknownKeys: [UInt8: Int] {
        drafts.reduce(into: [:]) { keys, draft in keys.merge(draft.unknownKeys, uniquingKeysWith: +) }
    }
    /// Tells whether the app still works on files, so that something can change.
    var isBusy: Bool { jobs.isBusy }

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
        replacedSong = song.flatMap(shelf.earlierVersion)
        self.folder = folder
        self.drumMapChanged = drumMapChanged
    }

    /// Takes files and the content of folders, whose names tell what they hold.
    func add(_ urls: [URL]) async {
        await add(urls, as: nil)
    }

    /// Takes files and the content of folders, which can come one after the other.
    ///
    /// - Parameters:
    ///   - urls: The places of the files and folders.
    ///   - part: What each audio file among them holds, or nothing if their names decide.
    func add(_ urls: [URL], as part: RecordingPart?) async {
        // Files that the system hands over one by one belong together, so each keeps its message.
        if !isBusy {
            problems = []
        }
        await jobs.run { [self] in
            let harvest: FileCollector.Harvest = await FileCollector(folder: folder).collect(urls)
            problems += harvest.failures.map { failure in
                "“\(failure.name)” did not come in. \(ErrorWords.text(for: failure.error))"
            }
            if harvest.files.isEmpty, harvest.failures.isEmpty, !problems.contains(Self.kindsNote) {
                problems += [Self.kindsNote]
            }
            await takeDrumMap(from: harvest.files)
            takeSongs(from: harvest.files, as: part)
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
        let taken: [URL?] = [draft.files.midi, draft.files.audio, draft.files.drums]
        files.removeAll { file in taken.contains(file.url) }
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

    /// Lets the files of a song take the place of those in the library, or makes a song of their own of them.
    func setReplacesEarlier(_ replacesEarlier: Bool, for draft: ImportDraft) async {
        draft.replacesEarlier = replacesEarlier
        await jobs.run(read)
    }

    /// Lets the recordings of the band and of the drums change their places.
    func swapRecordings(of draft: ImportDraft) async {
        await jobs.run { [self] in
            for index: Int in files.indices {
                if files[index].url == draft.files.audio {
                    files[index].chosenPart = .drums
                } else if files[index].url == draft.files.drums {
                    files[index].chosenPart = .band
                }
            }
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

    /// Takes new files of songs, where a file with the same name is a better version of the one before.
    private func takeSongs(from new: [ImportFile], as part: RecordingPart?) {
        var songs: [ImportFile] = new.filter { file in file.kind != .drumMap }
        for index: Int in songs.indices where songs[index].kind == .audio {
            songs[index].chosenPart = part
        }
        files.removeAll { old in
            replacedSong == nil
                ? songs.contains(where: old.isEarlierVersion) : songs.contains(where: old.isForSamePart)
        }
        files += songs
        sortFiles()
    }

    /// Sorts all files into songs and keeps what the drummer has entered for them.
    private func sortFiles() {
        let new: [ImportDraft]
        if let song: EarlierVersion = replacedSong {
            new = [ImportDraft(newVersionOf: song, files: files)].compactMap(\.self)
            leftovers = []
        } else {
            let sorter: ImportSorter = .init(files, for: shelf)
            new = sorter.drafts
            leftovers = sorter.leftovers
        }
        drafts = new.map { draft in
            if let same: ImportDraft = drafts.first(where: { old in old.files == draft.files }) {
                return same
            }
            if let old: ImportDraft = drafts.first(where: draft.isVersionOfSameSong) {
                draft.takeEntries(of: old)
            }
            return draft
        }
    }

    /// Reads all songs one after the other, because each recording needs much memory.
    private func read() async {
        for draft: ImportDraft in drafts {
            await draft.read(with: drumMap)
        }
    }

    deinit {
        // The system empties the folder for temporary files at some time anyway.
        try? FileManager.default.removeItem(at: folder)
    }
}
