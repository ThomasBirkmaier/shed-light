import Foundation
import SongFolder

/// A song whose files the drummer has chosen, so that neither their names nor their sounds change it any more.
struct ChosenSong {
    /// The MIDI file that the song had before the first choice; the song keeps it as its identity.
    let origin: URL
    /// The song of the library that gets the files, or nothing if they are a new song.
    let earlier: EarlierVersion?
    /// The name of the folder that the files came in, or nothing.
    let album: String?
    /// The MIDI file.
    private(set) var score: URL
    /// The new recording for each part; a new version of a song keeps the one in the library for the others.
    private(set) var recordings: [RecordingPart: URL]
    /// The recordings that the drummer does not want in this song.
    private(set) var refused: Set<URL>
    /// The recordings that the song had after the last choice, so that the drummer knows their parts.
    private(set) var confirmed: Set<URL>

    /// All files of the song.
    var files: Set<URL> { Set(recordings.values).union([score]) }

    /// Takes a song as it is before a choice.
    ///
    /// - Parameters:
    ///   - origin: The MIDI file that the song had before the first choice.
    ///   - earlier: The song of the library that gets the files, or nothing if they are a new song.
    ///   - files: The files.
    ///   - known: The song after the last choice, or nothing without any.
    init(origin: URL, earlier: EarlierVersion?, files: SongFiles, after known: Self?) {
        self.origin = origin
        self.earlier = earlier
        refused = known?.refused ?? []
        confirmed = known?.confirmed ?? []
        album = files.album
        score = files.midi
        recordings = [:]
        recordings[.band] = files.audio
        recordings[.drums] = files.drums
    }

    /// Gives the song another MIDI file.
    mutating func choose(score file: URL) { score = file }

    /// Gives a part of the song to a recording; one that had the other part changes places with the one here.
    ///
    /// - Parameters:
    ///   - recording: The recording, or nothing if none of the new ones should have this part.
    ///   - part: The part.
    ///   - offered: The recordings that the drummer could choose.
    mutating func choose(_ recording: URL?, as part: RecordingPart, among offered: Set<URL>) {
        let before: URL? = recordings[part]
        if let other: RecordingPart = recordings.first(where: { _, place in place == recording })?.key {
            recordings[other] = before
        }
        recordings[part] = recording
        refused = refused.union(offered).subtracting(files)
        confirmed = Set(recordings.values)
    }

    /// Takes a new version of a file for the one before, also if the drummer does not want it.
    mutating func replace(_ old: URL, with new: URL) {
        score = score == old ? new : score
        recordings = recordings.mapValues { file in file == old ? new : file }
        if refused.remove(old) != nil {
            refused.insert(new)
        }
        if confirmed.remove(old) != nil {
            confirmed.insert(new)
        }
    }

    /// Gives up a recording that another song gets.
    mutating func lose(_ recording: URL) {
        recordings = recordings.filter { _, file in file != recording }
    }
}
