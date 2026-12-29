import Foundation
import SongFolder

/// Makes songs of new files, some of which can be new versions of songs in the library.
struct ImportSorter {
    /// The songs: those that the drummer has put together, then the others in the order of their albums and names.
    private(set) var drafts: [ImportDraft] = []
    /// The audio files that belong to no song.
    private(set) var leftovers: [ImportFile] = []
    /// What the app knows by listening, and what it should still listen to.
    private(set) var hearing: Hearing

    /// Sorts files into songs.
    ///
    /// - Parameters:
    ///   - pile: The files.
    ///   - shelf: The library that the songs are for.
    init(_ pile: ImportPile, for shelf: SongShelf) {
        let round: ImportRound = .init(pile, for: shelf)
        hearing = round.hearing
        drafts = round.chosen.map { song, files in
            ImportDraft(files: files, earlier: song.earlier, origin: song.origin)
        }
        var recordings: [ImportFile] = round.leftovers
        for song: SongFiles in round.songs {
            let scoreName: String = song.midi.deletingPathExtension().lastPathComponent
            let owner: EarlierVersion? = shelf.earlierVersion(named: song.name, in: song.album)
            let scoreOwner: EarlierVersion? = shelf.earlierVersion(named: scoreName, in: song.album)
            if let owner: EarlierVersion, let scoreOwner: EarlierVersion, owner.id != scoreOwner.id {
                // The names belong to two songs of the library, so the files do not belong together.
                recordings += pile.files.filter { file in song.recordings.contains(file.url) }
                let score: SongFiles = .init(
                    name: scoreName,
                    album: song.album,
                    midi: song.midi,
                    audio: nil,
                    drums: nil
                )
                drafts.append(ImportDraft(files: score, earlier: free(scoreOwner)))
            } else {
                drafts.append(ImportDraft(files: song, earlier: free(owner ?? scoreOwner)))
            }
        }
        sort(recordings, for: shelf)
    }

    /// Makes a new version of one song of the library, whatever the names of the files say.
    ///
    /// - Parameters:
    ///   - pile: The files.
    ///   - song: The song.
    init(_ pile: ImportPile, for song: EarlierVersion) {
        hearing = .init(pile.heard)
        let known: ChosenSong? = pile.songs.first
        let new: [ImportFile] = pile.newFiles.filter { file in known?.refused.contains(file.url) != true }
        let recordings: [ImportFile] = new.filter { file in file.kind == .audio }
        let score: URL? = new.last { file in file.kind == .midi }?.url ?? known?.score ?? song.files?.midi
        if let score: URL, !pile.files.isEmpty {
            let members: [ImportFile] = hearing.members(of: score, among: recordings, own: recordings)
            let pair: RecordingPair = .init(members)
            let places: (band: URL?, drums: URL?) =
                known?.recordings(after: pair) ?? (pair.band?.url, pair.drums?.url)
            let files: SongFiles = .init(
                name: song.title,
                album: nil,
                midi: score,
                audio: places.band,
                drums: places.drums
            )
            drafts = [ImportDraft(files: files, earlier: song, origin: known?.origin ?? score)]
        }
        let used: [URL] = drafts.flatMap(\.files.recordings)
        leftovers = pile.files.filter { file in file.kind == .audio && !used.contains(file.url) }
    }

    /// Finds the songs of the library for recordings that come without a MIDI file.
    private mutating func sort(_ files: [ImportFile], for shelf: SongShelf) {
        var recordings: [ImportFile] = files
        while let recording: ImportFile = recordings.first {
            // The band and the drums of a song can come together.
            let others: [ImportFile] = recordings.filter { file in
                file.album == recording.album && PartName.areOfSameSong(file.name, recording.name)
            }
            recordings.removeAll(where: others.contains)
            let earlier: EarlierVersion? = shelf.earlierVersion(named: recording.name, in: recording.album)
            guard let song: EarlierVersion = free(earlier), let score: URL = song.files?.midi else {
                leftovers += others
                continue
            }
            let pair: RecordingPair = .init(hearing.members(of: score, among: others, own: others))
            let new: SongFiles = .init(
                name: recording.songTitle,
                album: recording.album,
                midi: score,
                audio: pair.band?.url,
                drums: pair.drums?.url
            )
            drafts.append(ImportDraft(files: new, earlier: song))
            leftovers += others.filter { file in !new.recordings.contains(file.url) }
        }
    }

    /// Returns a song of the library unless it gets a new version already, because it can take only one.
    private func free(_ song: EarlierVersion?) -> EarlierVersion? {
        drafts.contains { draft in draft.earlier?.id == song?.id } ? nil : song
    }
}
