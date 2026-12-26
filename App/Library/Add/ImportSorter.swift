import Foundation
import SongFolder

/// Makes songs of new files, some of which can be new versions of songs in the library.
struct ImportSorter {
    /// The songs in the order of their albums and names.
    private(set) var drafts: [ImportDraft] = []
    /// The audio files that belong to no song.
    private(set) var leftovers: [ImportFile] = []

    /// Sorts files into songs.
    ///
    /// - Parameters:
    ///   - files: The files.
    ///   - shelf: The library that the songs are for.
    init(_ files: [ImportFile], for shelf: SongShelf) {
        let pairing: ImportPairing = .init(files)
        var recordings: [ImportFile] = pairing.leftovers
        for song: SongFiles in pairing.songs {
            let scoreName: String = song.midi.deletingPathExtension().lastPathComponent
            let owner: EarlierVersion? = shelf.earlierVersion(named: song.name, in: song.album)
            let scoreOwner: EarlierVersion? = shelf.earlierVersion(named: scoreName, in: song.album)
            if let owner: EarlierVersion, let scoreOwner: EarlierVersion, owner.id != scoreOwner.id {
                // The names belong to two songs of the library, so the files do not belong together.
                recordings += files.filter { file in [song.audio, song.drums].contains(file.url) }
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
        while let recording: ImportFile = recordings.first {
            // The band and the drums of a song can come without its MIDI file.
            let others: [ImportFile] = recordings.filter { file in
                file.album == recording.album && PartName.areOfSameSong(file.name, recording.name)
            }
            let song: EarlierVersion? = free(shelf.earlierVersion(named: recording.name, in: recording.album))
            let draft: ImportDraft? = song.flatMap { song in ImportDraft(newVersionOf: song, files: others) }
            if let draft: ImportDraft {
                drafts.append(draft)
            }
            let taken: [URL?] = [draft?.files.audio, draft?.files.drums]
            leftovers += others.filter { file in !taken.contains(file.url) }
            recordings.removeAll(where: others.contains)
        }
    }

    /// Returns a song of the library unless it gets a new version already, because it can take only one.
    private func free(_ song: EarlierVersion?) -> EarlierVersion? {
        drafts.contains { draft in draft.earlier?.id == song?.id } ? nil : song
    }
}
