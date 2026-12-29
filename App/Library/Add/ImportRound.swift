import Foundation
import PracticeCore
import SongFolder

/// Sorts files into songs, some of which the drummer has put together already.
///
/// It sorts all files as if the drummer had chosen nothing, and gives the chosen songs their files then. So a choice
/// for one song changes another one only if that loses the chosen file.
struct ImportRound {
    /// The songs that the drummer has put together, each with the files that it has now.
    private(set) var chosen: [(song: ChosenSong, files: SongFiles)] = []
    /// The other songs in the order of their albums and names.
    private(set) var songs: [SongFiles]
    /// The audio files that belong to no song.
    private(set) var leftovers: [ImportFile]
    /// What the app knows by listening, and what it should still listen to.
    private(set) var hearing: Hearing

    /// Sorts files into songs.
    ///
    /// - Parameters:
    ///   - pile: The files.
    ///   - shelf: The library that the songs are for.
    init(_ pile: ImportPile, for shelf: SongShelf) {
        let refused: Set<URL> = pile.songs.reduce(into: []) { files, song in files.formUnion(song.refused) }
        let pairing: ImportPairing = .init(
            pile.files,
            besides: [],
            refused: refused,
            hearing: Hearing(pile.heard)
        )
        hearing = pairing.hearing
        let choices: [ChosenSong] = pile.songs.map { song in
            song.takingScore(from: pile.files, besides: pile.songs)
        }
        let taken: Set<URL> = choices.reduce(into: []) { files, song in files.formUnion(song.files) }
        songs = pairing.songs.filter { song in !taken.contains(song.midi) }
        let used: Set<URL> = taken.union(songs.flatMap(\.recordings))
        let unused: [ImportFile] = pile.files.filter { file in
            file.kind == .audio && !used.contains(file.url)
        }
        songs = songs.map { song in song.without(taken, among: unused) }
        let placed: Set<URL> = taken.union(songs.flatMap(\.recordings))
        leftovers = pile.files.filter { file in file.kind == .audio && !placed.contains(file.url) }
        // A recording with the name of a song in the library is a new version of its recording.
        let owners: [URL: LibrarySong.ID] = leftovers.reduce(into: [:]) { owners, file in
            owners[file.url] = shelf.earlierVersion(named: file.name, in: file.album)?.id
        }
        for song: ChosenSong in choices {
            let free: [ImportFile] = leftovers.filter { file in
                owners[file.url].map { owner in owner == song.earlier?.id } ?? true
            }
            let files: SongFiles = song.files(filledWith: free, for: shelf)
            leftovers.removeAll { file in files.recordings.contains(file.url) }
            chosen.append((song, files))
        }
        if !choices.isEmpty {
            placeLeftovers(besides: refused.union(owners.keys))
        }
    }

    /// Looks again for the songs of the files that are left over, because the choices can make them clear.
    ///
    /// - Parameter fixed: The recordings that cannot belong to one of these songs.
    private mutating func placeLeftovers(besides fixed: Set<URL>) {
        let scores: [ImportFile] = songs.filter(\.recordings.isEmpty).map { song in
            ImportFile(url: song.midi, kind: .midi, album: song.album)
        }
        let pairing: ImportPairing = .init(
            scores + leftovers.filter { file in !fixed.contains(file.url) },
            besides: chosen.map(\.files),
            refused: [],
            hearing: hearing
        )
        hearing = pairing.hearing
        songs = songs.map { song in pairing.songs.first { new in new.midi == song.midi } ?? song }
        let placed: [URL] = songs.flatMap(\.recordings)
        leftovers.removeAll { file in placed.contains(file.url) }
    }
}
