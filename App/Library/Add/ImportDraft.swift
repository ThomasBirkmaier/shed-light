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
    /// The song of the library that these files can be a new version of, or nothing if there is none.
    let earlier: EarlierVersion?
    /// The title that the song gets.
    var title: String
    /// Tells whether the files take the place of those in the library, or become a song of their own.
    var replacesEarlier: Bool {
        didSet {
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
    /// What the app heard in a recording, or nothing before it listened to one.
    @ObservationIgnored private var heard: (file: URL, analysis: RecordingAnalysis)?

    /// The song whose place the files take, or nothing if they become a song of their own.
    var replaced: EarlierVersion? { replacesEarlier ? earlier : nil }

    /// The recording of the band: what comes without one keeps the recording in the library.
    var audio: URL? { files.audio ?? replaced?.files?.audio }

    /// The recording of the drums: what comes without one keeps the recording in the library.
    var drums: URL? { files.drums ?? replaced?.files?.drums }

    /// The album that the song comes from, or nothing for a single song: the folder counts more than the recording.
    var album: String? { files.album ?? tags?.album }

    /// Tells whether only recordings are new.
    var keepsScore: Bool { files.midi == earlier?.files?.midi }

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
    init(files: SongFiles, earlier: EarlierVersion?) {
        self.files = files
        self.earlier = earlier
        title = earlier?.title ?? files.name
        replacesEarlier = earlier != nil
        ownDrumMap = earlier?.drumMap
    }

    /// Takes new files of a song in the library, and its MIDI file if none is new.
    ///
    /// It fails without a new file or without any MIDI file.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - files: The new files, of which the last one of each kind counts.
    convenience init?(newVersionOf song: EarlierVersion, files: [ImportFile]) {
        let score: ImportFile? = files.last { file in file.kind == .midi }
        let recordings: RecordingPair = .init(files.filter { file in file.kind == .audio })
        let first: ImportFile? = score ?? recordings.band ?? recordings.drums
        guard let name: String = first?.songTitle, let midi: URL = score?.url ?? song.files?.midi
        else {
            return nil
        }
        self.init(
            files: SongFiles(
                name: name,
                album: nil,
                midi: midi,
                audio: recordings.band?.url,
                drums: recordings.drums?.url
            ),
            earlier: song
        )
    }

    /// Tells whether another draft is for the same song of the library.
    func isVersionOfSameSong(as other: ImportDraft) -> Bool {
        earlier != nil && earlier?.id == other.earlier?.id
    }

    /// Takes what the drummer has entered for a draft of the same song with other files.
    func takeEntries(of old: ImportDraft) {
        title = old.title
        // Without a MIDI file of its own, it cannot become another song.
        replacesEarlier = old.replacesEarlier || keepsScore
        ownDrumMap = old.ownDrumMap
        if files.midi == old.files.midi {
            unknownKeys = old.unknownKeys
        }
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
    /// - Parameter common: The drum map for all songs.
    func read(with common: DrumMap) async {
        await readTags()
        do {
            let analysis: RecordingAnalysis? = try await listen()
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

    /// Reads what the recording says about itself; a title that the drummer entered stays.
    private func readTags() async {
        guard tags == nil, let file: URL = files.audio ?? files.drums else {
            return
        }
        let read: SongTags = await .read(from: file)
        tags = read
        if earlier == nil, title == files.name, let name: String = read.title {
            title = name
        }
    }

    /// Listens to a recording unless the app has heard it already.
    ///
    /// The drums alone tell best where the strokes lie, and both recordings start at the same moment.
    private func listen() async throws -> RecordingAnalysis? {
        guard let file: URL = drums ?? audio else {
            return nil
        }
        if let heard: (file: URL, analysis: RecordingAnalysis), heard.file == file {
            return heard.analysis
        }
        let analysis: RecordingAnalysis = try await .listen(to: file)
        heard = (file, analysis)
        return analysis
    }
}
