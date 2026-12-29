public import Foundation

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
    public private(set) var songs: [SongFiles] = []
    /// The audio files that belong to no song.
    public private(set) var leftovers: [ImportFile] = []
    /// What the app knows by listening, and what it should still listen to.
    public private(set) var hearing: Hearing

    /// The songs that the drummer has put together already.
    private let finished: [SongFiles]
    /// The recordings that belong to another song only if they have its name.
    private let refused: Set<URL>

    /// Sorts files into songs by their names.
    public init(_ files: [ImportFile]) {
        self.init(files, besides: [], refused: [], hearing: Hearing([]))
    }

    /// Sorts files into songs by their sound and their names.
    ///
    /// - Parameters:
    ///   - files: The files.
    ///   - finished: The songs that the drummer has put together already, with other files.
    ///   - refused: The recordings that the drummer does not want in one of these songs. They belong to another song
    ///     only if they have its name.
    ///   - hearing: What the app heard so far.
    public init(
        _ files: [ImportFile],
        besides finished: [SongFiles],
        refused: Set<URL>,
        hearing: Hearing
    ) {
        self.finished = finished
        self.refused = refused
        self.hearing = hearing
        let groups: [String?: [ImportFile]] = .init(grouping: files, by: \.album)
        for album: String? in groups.keys.sorted(by: { first, second in (first ?? "") < (second ?? "") }) {
            pair(groups[album] ?? [], in: album)
        }
    }

    /// Returns the files of a song.
    private static func files(of group: Group) -> SongFiles {
        let pair: RecordingPair = .init(group.recordings)
        let score: ImportFile = group.score
        // An export with one name for everything says nothing about the part.
        let isSameName: Bool = pair.drums?.name.lowercased() == score.name.lowercased()
        let isBand: Bool = pair.band == nil && pair.drums?.content == nil && isSameName
        return SongFiles(
            name: (pair.band ?? pair.drums ?? score).songTitle,
            album: score.album,
            midi: score.url,
            audio: isBand ? pair.drums?.url : pair.band?.url,
            drums: isBand ? nil : pair.drums?.url
        )
    }

    /// Finds the only song that files without a partner can belong to.
    private static func onlySong(in groups: [Group], besides others: [SongFiles]) -> Int? {
        let alone: [Int] = groups.indices.filter { index in groups[index].recordings.isEmpty }
        if groups.count == 1, others.isEmpty {
            return 0
        }
        return alone.count == 1 && !others.contains(where: \.recordings.isEmpty) ? alone.first : nil
    }

    /// Sorts the files of one folder into songs.
    private mutating func pair(_ files: [ImportFile], in album: String?) {
        let recordings: [ImportFile] = files.filter { file in file.kind == .audio }
        var groups: [Group] = files.filter { file in file.kind == .midi }.map { score in Group(score: score) }
        var used: Set<URL> = []
        for index: Int in groups.indices {
            let score: ImportFile = groups[index].score
            let own: [ImportFile] = recordings.filter { file in
                PartName.areOfSameSong(file.name, score.name) && !used.contains(file.url)
            }
            let members: [ImportFile] = hearing.members(of: score.url, among: own, own: own)
            groups[index].recordings = members.filter(RecordingPair(members).contains)
            used.formUnion(groups[index].recordings.map(\.url))
        }
        let others: [SongFiles] = finished.filter { song in song.album == album }
        if let index: Int = Self.onlySong(in: groups, besides: others) {
            let own: [URL] = groups[index].recordings.map(\.url)
            let candidates: [ImportFile] = recordings.filter { file in
                own.contains(file.url) || !used.contains(file.url)
            }
            let members: [ImportFile] = self.recordings(for: groups[index].score, among: candidates)
                .filter { file in !refused.contains(file.url) || own.contains(file.url) }
            if !members.isEmpty {
                groups[index].recordings = members
                used = Set(groups.flatMap(\.recordings).map(\.url))
            }
        }
        songs += groups.map(Self.files).sorted { first, second in
            // Song 2 comes before song 10, as in the Files app.
            first.name.localizedStandardCompare(second.name) == .orderedAscending
        }
        leftovers += recordings.filter { file in !used.contains(file.url) }
    }

    /// Finds the recordings of the only song that they can belong to, or returns none if that is not clear.
    private mutating func recordings(
        for score: ImportFile,
        among candidates: [ImportFile]
    ) -> [ImportFile] {
        let own: [ImportFile] = candidates.filter { file in PartName.areOfSameSong(file.name, score.name) }
        let members: [ImportFile] = hearing.members(of: score.url, among: candidates, own: own)
        // Two files with the same name are two versions of the same recording.
        let names: Set<PartName> = .init(members.map { file in PartName(file.name) })
        let pair: RecordingPair = .init(members)
        let isHeard: Bool = members.allSatisfy { file in file.content != nil }
        let fits: Bool = isHeard || members.count <= Self.mostRecordings && members.allSatisfy(pair.contains)
        // Next to the band and the drums, a recording of everything stays over. The app hears that, too.
        return names.count == members.count && (fits || Set(names.map(\.songKey)).count == 1)
            ? members.filter(pair.contains) : []
    }
}
