import Foundation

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
                // The names belong to two songs of the library, so the two files do not belong together.
                recordings += files.filter { file in file.url == song.audio }
                let score: SongFiles = .init(name: scoreName, album: song.album, midi: song.midi, audio: nil)
                drafts.append(ImportDraft(files: score, earlier: free(scoreOwner)))
            } else {
                drafts.append(ImportDraft(files: song, earlier: free(owner ?? scoreOwner)))
            }
        }
        for recording: ImportFile in recordings {
            let song: EarlierVersion? = shelf.earlierVersion(named: recording.name, in: recording.album)
            let draft: ImportDraft? = free(song).flatMap { song in
                ImportDraft(newVersionOf: song, files: [recording])
            }
            if let draft: ImportDraft {
                drafts.append(draft)
            } else {
                leftovers.append(recording)
            }
        }
    }

    /// Returns a song of the library unless it gets a new version already, because it can take only one.
    private func free(_ song: EarlierVersion?) -> EarlierVersion? {
        drafts.contains { draft in draft.earlier?.id == song?.id } ? nil : song
    }
}
