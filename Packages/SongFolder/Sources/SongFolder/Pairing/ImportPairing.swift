/// Finds out which files belong to the same song: a MIDI file, a recording of the band and one of the drums.
///
/// Files of one folder with the same name belong together. If a folder then still has files without a partner and only
/// one song that they can belong to, they belong to it, because music programs name the files of a song differently.
public struct ImportPairing: Sendable {
    /// A MIDI file with its recordings.
    private struct Group {
        /// The MIDI file.
        let score: ImportFile
        /// The recordings so far.
        var recordings: [ImportFile] = []
    }

    /// The number of recordings that a song can have.
    private static let mostRecordings: Int = 2

    /// The songs in the order of their albums and names.
    public let songs: [SongFiles]
    /// The audio files that belong to no song.
    public let leftovers: [ImportFile]

    /// Sorts files into songs.
    public init(_ files: [ImportFile]) {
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
        var recordings: [ImportFile] = files.filter { file in file.kind == .audio }
        let named: [String: [ImportFile]] = .init(grouping: recordings) { file in
            PartName(file.name).songKey
        }
        var groups: [Group] = files.filter { file in file.kind == .midi }.map { score in Group(score: score) }
        var used: Set<ImportFile> = []
        for index: Int in groups.indices {
            let sameName: [ImportFile] = named[PartName(groups[index].score.name).songKey] ?? []
            let free: [ImportFile] = sameName.filter { file in !used.contains(file) }
            let own: RecordingPair = .init(free)
            groups[index].recordings = free.filter(own.contains)
            used.formUnion(groups[index].recordings)
        }
        recordings.removeAll(where: used.contains)
        let alone: [Int] = groups.indices.filter { index in groups[index].recordings.isEmpty }
        if let index: Int = alone.count == 1 ? alone.first : groups.count == 1 ? 0 : nil {
            let all: [ImportFile] = groups[index].recordings + recordings
            // Two files with the same name are two versions of the same recording.
            let names: Set<PartName> = .init(all.map { file in PartName(file.name) })
            let pair: RecordingPair = .init(all)
            let fits: Bool = all.count <= mostRecordings && all.allSatisfy(pair.contains)
            // Next to the band and the drums, a recording of everything stays over.
            if names.count == all.count, fits || Set(names.map(\.songKey)).count == 1 {
                groups[index].recordings = all.filter(pair.contains)
                recordings = all.filter { file in !pair.contains(file) }
            }
        }
        let sorted: [SongFiles] = groups.map { group in Self.files(of: group) }
            .sorted { first, second in first.name < second.name }
        return (sorted, recordings)
    }

    /// Returns the files of a song.
    private static func files(of group: Group) -> SongFiles {
        let pair: RecordingPair = .init(group.recordings)
        let score: ImportFile = group.score
        // An export with one name for everything says nothing about the part.
        let isSameName: Bool = pair.drums?.name.lowercased() == score.name.lowercased()
        let isBand: Bool = pair.band == nil && pair.drums?.chosenPart == nil && isSameName
        return SongFiles(
            name: (pair.band ?? pair.drums ?? score).songTitle,
            album: score.album,
            midi: score.url,
            audio: isBand ? pair.drums?.url : pair.band?.url,
            drums: isBand ? nil : pair.drums?.url
        )
    }
}
