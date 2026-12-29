import Foundation
import Observation
import PracticeCore
import SongFolder

/// A song that waits to come into the library.
@Observable
final class ImportDraft: Identifiable {
    /// How far the app is with the files.
    enum State {
        case failed(String)
        case reading
        case ready(SongReading)
    }

    /// The files of the song.
    let files: SongFiles
    /// The MIDI file that the song had before the drummer chose any file for it.
    let origin: URL
    /// The song of the library that these files can be a new version of, or nothing if there is none.
    private(set) var earlier: EarlierVersion?
    /// The title that the song gets.
    var title: String
    /// Tells whether the files take the place of those in the library, or become a song of their own.
    var replacesEarlier: Bool {
        didSet {
            if title == automaticTitle(replacing: oldValue) {
                title = automaticTitle(replacing: replacesEarlier)
            }
            // The song can have another drum map now, which knows other keys.
            unknownKeys = [:]
        }
    }
    /// The drum of each key in this song, or nothing if the song uses the drum map for all songs.
    private(set) var ownDrumMap: DrumMap?
    /// The keys that had no drum when the app read the song first, with the number of strokes on them.
    private(set) var unknownKeys: [UInt8: Int] = [:]
    /// What the recording says about itself, or nothing before the app has read it.
    private(set) var tags: SongTags?
    /// How far the app is with the files.
    private(set) var state: State = .reading
    /// What the recording of the song has to do with that of its drums, or nothing without both or before the app
    /// has compared them.
    private(set) var comparison: SoundComparison?

    /// Tells whether the song still has the drums in it although they have a recording of their own.
    var hasDrumsTwice: Bool { comparison.map { shared in shared != .different } ?? false }

    /// Tells whether the title is neither that of the files nor that of the song in the library.
    private var hasEnteredTitle: Bool { title != automaticTitle(replacing: replacesEarlier) }

    /// The MIDI file with the folder that it came in.
    private var score: ImportFile { ImportFile(url: files.midi, kind: .midi, album: files.album) }

    /// The song whose place the files take, or nothing if they become a song of their own.
    var replaced: EarlierVersion? { replacesEarlier ? earlier : nil }

    /// The recording of the band: what comes without one keeps the recording in the library.
    var audio: URL? { files.audio ?? replaced?.files?.audio }

    /// The recording of the drums: what comes without one keeps the recording in the library.
    var drums: URL? { files.drums ?? replaced?.files?.drums }

    /// The album that the song comes from, or nothing for a single song: the folder counts more than the recording.
    var album: String? { files.album ?? tags?.album }

    /// Tells whether the song keeps the MIDI file in the library.
    var keepsScore: Bool { files.midi == earlier?.files?.midi }

    /// Tells whether the song gets anything new.
    var isNew: Bool { !keepsScore || !files.recordings.isEmpty }

    /// Tells whether the song has a drum map of its own.
    var usesOwnDrumMap: Bool { replacesEarlier && ownDrumMap != nil }

    /// What the app read, or nothing if it is not ready or cannot use the files.
    var reading: SongReading? {
        guard case .ready(let reading) = state else {
            return nil
        }
        return reading
    }

    /// Takes the files of a song.
    ///
    /// - Parameters:
    ///   - files: The files.
    ///   - earlier: The song of the library that these files can be a new version of, or nothing if there is none.
    ///   - origin: The MIDI file that the song had before the drummer chose any file for it.
    init(files: SongFiles, earlier: EarlierVersion?, origin: URL) {
        self.files = files
        self.earlier = earlier
        self.origin = origin
        title = earlier?.title ?? files.name
        replacesEarlier = earlier != nil
        ownDrumMap = earlier?.drumMap
    }

    /// Takes files that nobody chose for the song.
    ///
    /// - Parameters:
    ///   - files: The files.
    ///   - earlier: The song of the library that these files can be a new version of, or nothing if there is none.
    convenience init(files: SongFiles, earlier: EarlierVersion?) {
        self.init(files: files, earlier: earlier, origin: files.midi)
    }

    /// Tells whether another draft is for the same song of the library.
    func isVersionOfSameSong(as other: ImportDraft) -> Bool {
        earlier != nil && earlier?.id == other.earlier?.id
    }

    /// Finds the draft that this one follows, because the drummer added files or chose others.
    func predecessor(among drafts: [ImportDraft]) -> ImportDraft? {
        drafts.first(where: isVersionOfSameSong)
            ?? drafts.first { draft in draft.origin == origin }
            ?? drafts.first { draft in !Set(draft.files.recordings).isDisjoint(with: files.recordings) }
            // All files of the song can have come again. In the library, all MIDI files have the same name.
            ?? drafts.first { draft in !keepsScore && draft.score.isEarlierVersion(of: score) }
    }

    /// Takes what the drummer has entered for a draft of the same song with other files.
    func takeEntries(of old: ImportDraft) {
        if isVersionOfSameSong(as: old) {
            // Without a MIDI file of its own, it cannot become another song.
            replacesEarlier = old.replacesEarlier || keepsScore
            if old.hasEnteredTitle {
                title = old.title
            }
            ownDrumMap = old.ownDrumMap
        } else if earlier == nil, old.hasEnteredTitle {
            title = old.title
        }
        if files.midi == old.files.midi {
            unknownKeys = old.unknownKeys
        }
    }

    /// Returns the title that the song has if the drummer enters none.
    ///
    /// A song of its own does not get the title of the one in the library.
    private func automaticTitle(replacing replacesEarlier: Bool) -> String {
        if replacesEarlier, let earlier: EarlierVersion {
            return earlier.title
        }
        let name: String? = tags?.title
        return name == earlier?.title ? files.name : name ?? files.name
    }

    /// Takes note that the song in the library has got other files, so the app has to read all of them again.
    ///
    /// Everything else that the draft knows about the song stays, because it tells what the drummer changed here.
    func follow(_ current: EarlierVersion) {
        earlier?.files = current.files
        earlier?.fileChanges = current.fileChanges
        state = .reading
    }

    /// Returns the drum of each key in the song.
    ///
    /// - Parameter common: The drum map for all songs.
    /// - Returns: The drum map of the song, or that for all songs if it has none.
    func drumMap(or common: DrumMap) -> DrumMap {
        usesOwnDrumMap ? ownDrumMap ?? common : common
    }

    /// Gives a key another drum, or none, if the song has a drum map of its own.
    func assign(_ instrument: DrumInstrument?, toKey key: UInt8) {
        ownDrumMap = ownDrumMap?.assigning(instrument, toKey: key)
    }

    /// Reads the files, or reads the MIDI file again for another drum map or another recording.
    ///
    /// - Parameters:
    ///   - common: The drum map for all songs.
    ///   - ear: Listens to the recordings.
    func read(with common: DrumMap, by ear: RecordingEar) async {
        await readTags()
        do {
            // The drums alone tell best where the strokes lie, and both recordings start at the same moment.
            let analysis: RecordingAnalysis? =
                if let file: URL = drums ?? audio { try await ear.listen(to: file) } else { nil }
            let drumMap: DrumMap = drumMap(or: common)
            let song: SongReading = try await SongReader.read(
                files.midi,
                recording: analysis,
                drumMap: drumMap,
                after: replaced?.placement ?? .unmeasured
            )
            unknownKeys.merge(song.song.score.source.unknownKeys) { _, new in new }
            state = .ready(song)
        } catch {
            state = .failed(ErrorWords.text(for: error))
        }
    }

    /// Finds out whether the drums sound in the recording of the song, too.
    ///
    /// Until then, the app has read only the drums. So a recording that it cannot read shows itself here.
    ///
    /// - Parameter ear: Listens to the recordings.
    func findDrumsInSong(by ear: RecordingEar) async {
        guard reading != nil, let audio: URL, let drums: URL else {
            comparison = nil
            return
        }
        do {
            comparison = try await ear.compare(audio, with: drums)
        } catch {
            comparison = nil
            state = .failed(ErrorWords.text(for: error))
        }
    }

    /// Reads what the recording says about itself; a title that the drummer entered stays.
    private func readTags() async {
        guard tags == nil, let file: URL = files.audio ?? files.drums else {
            return
        }
        let read: SongTags = await .read(from: file)
        let hadEnteredTitle: Bool = hasEnteredTitle
        tags = read
        if !hadEnteredTitle {
            title = automaticTitle(replacing: replacesEarlier)
        }
    }
}
