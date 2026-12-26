/// Finds out which files belong to the same song.
///
/// Files of one folder with the same name belong together. If a folder then still has one MIDI file and one audio
/// file, those two belong together as well, because music programs name them differently.
nonisolated struct ImportPairing: Equatable {
    /// The songs in the order of their albums and names.
    let songs: [SongFiles]
    /// The audio files that belong to no song.
    let leftovers: [ImportFile]

    /// Sorts files into songs.
    init(_ files: [ImportFile]) {
        let groups: [String?: [ImportFile]] = .init(grouping: files, by: \.album)
        let albums: [String?] = groups.keys.sorted { first, second in (first ?? "") < (second ?? "") }
        let parts: [(songs: [SongFiles], leftovers: [ImportFile])] = albums.map { album in
            Self.pair(groups[album] ?? [])
        }
        songs = parts.flatMap(\.songs)
        leftovers = parts.flatMap(\.leftovers)
    }

    /// Sorts the files of one folder into songs.
    private static func pair(_ files: [ImportFile]) -> (songs: [SongFiles], leftovers: [ImportFile]) {
        let scores: [ImportFile] = files.filter { file in file.kind == .midi }
        var recordings: [ImportFile] = files.filter { file in file.kind == .audio }
        var partners: [ImportFile: ImportFile] = [:]
        for score: ImportFile in scores {
            if let index: Int = recordings.lastIndex(where: { other in Self.matches(other, score) }) {
                partners[score] = recordings.remove(at: index)
            }
        }
        let alone: [ImportFile] = scores.filter { score in partners[score] == nil }
        if let score: ImportFile = alone.first, alone.count == 1, recordings.count == 1 {
            partners[score] = recordings.removeLast()
        }
        let pairs: [SongFiles] = scores.map { score in
            SongFiles(
                name: partners[score]?.name ?? score.name,
                album: score.album,
                midi: score.url,
                audio: partners[score]?.url
            )
        }
        return (pairs.sorted { first, second in first.name < second.name }, recordings)
    }

    /// Tells whether two files have the same name.
    private static func matches(_ first: ImportFile, _ second: ImportFile) -> Bool {
        first.name.lowercased() == second.name.lowercased()
    }
}
