import Foundation
import SongFolder

/// The files of new songs, or of a new version of a song, with what the drummer chose for them.
struct ImportPile {
    /// All files so far.
    private(set) var files: [ImportFile] = []
    /// The songs whose files the drummer has chosen.
    private(set) var songs: [ChosenSong] = []
    /// What the app heard in the recordings.
    private(set) var heard: [HeardRecordings] = []
    /// The files that were here before the last choice of the drummer, or before others came for the same song.
    private var earlier: Set<URL> = []

    /// The files that came after the last choice of the drummer.
    var newFiles: [ImportFile] { files.filter { file in !earlier.contains(file.url) } }

    /// Takes new files, where a file with the same name is a better version of the one before.
    ///
    /// What the drummer chose for the one before holds for the new one, too.
    mutating func add(_ new: [ImportFile]) {
        var latest: [ImportFile] = []
        for file: ImportFile in new {
            if let old: ImportFile = version(before: file) {
                files.removeAll { other in other == old }
                for index: Int in songs.indices {
                    songs[index].replace(old.url, with: file.url)
                }
            }
            latest.append(file)
        }
        files += latest
    }

    /// Finds the file that a new one is a better version of.
    ///
    /// A song can have two recordings with the same name, of which most likely that of the song comes again.
    private func version(before new: ImportFile) -> ImportFile? {
        let versions: [ImportFile] = files.filter { file in file.isEarlierVersion(of: new) }
        let drums: [URL] = songs.compactMap { song in song.recordings[.drums] }
        return versions.first { file in !drums.contains(file.url) } ?? versions.first
    }

    /// Takes new files of a song in the library, which count more than those before.
    ///
    /// The folder that they come from does not matter.
    ///
    /// - Parameters:
    ///   - new: The files.
    ///   - song: The song as it is so far, or nothing if these are the first files.
    mutating func add(_ new: [ImportFile], for song: ChosenSong?) {
        // The drummer can still choose the recordings that came before.
        earlier = .init(files.map(\.url))
        songs = [song].compactMap(\.self)
        add(new.map { file in ImportFile(url: file.url, kind: file.kind, album: nil) })
    }

    /// Takes a new file for a part of a song, whatever its name says.
    ///
    /// - Parameters:
    ///   - new: The file.
    ///   - part: The part.
    ///   - song: The song as it is so far.
    ///   - others: The other songs.
    mutating func add(_ new: URL, as part: SongPart, of song: ChosenSong, besides others: [SongFiles]) {
        var changed: ChosenSong = song
        guard let recording: RecordingPart = part.recording else {
            files.removeAll { file in file.url == song.score }
            files.append(ImportFile(url: new, kind: .midi, album: song.album))
            changed.choose(score: new)
            keep(changed)
            return
        }
        let file: ImportFile = .init(url: new, kind: .audio, album: song.album)
        let used: Set<URL> = song.files.union(others.flatMap(\.recordings))
        for old: ImportFile in files where old.isEarlierVersion(of: file) {
            // Another song can have another file with the same name, but the same file belongs to one song only.
            let isFree: Bool = old.url == song.recordings[recording] || !used.contains(old.url)
            if isFree || old.hasSameContent(as: file) {
                files.removeAll { other in other == old }
                changed.lose(old.url)
                for index: Int in songs.indices {
                    songs[index].lose(old.url)
                }
            }
        }
        files.append(file)
        choose(new, as: recording, of: changed, besides: others)
    }

    /// Gives a part of a song to a recording, and leaves out the recordings without a part.
    ///
    /// - Parameters:
    ///   - recording: The recording, or nothing if none of the new ones should have this part.
    ///   - part: The part.
    ///   - song: The song as it is so far.
    ///   - others: The other songs.
    mutating func choose(
        _ recording: URL?,
        as part: RecordingPart,
        of song: ChosenSong,
        besides others: [SongFiles]
    ) {
        var changed: ChosenSong = song
        let offered: [ImportFile] = recordings(in: song.album, besides: others)
        changed.choose(recording, as: part, among: Set(offered.map(\.url)))
        keep(changed)
    }

    /// Remembers the files of a song, which the drummer has chosen now.
    private mutating func keep(_ song: ChosenSong) {
        songs.removeAll { other in other.origin == song.origin }
        songs.append(song)
        earlier = .init(files.map(\.url))
    }

    /// Returns the recordings among which the drummer can choose the song and its drums.
    ///
    /// - Parameters:
    ///   - album: The name of the folder that the files of the song came in, or nothing.
    ///   - others: The other songs, whose recordings have their place already.
    /// - Returns: The recordings, also those that have no place in the song.
    func recordings(in album: String?, besides others: [SongFiles]) -> [ImportFile] {
        let taken: Set<URL> = .init(others.flatMap(\.recordings))
        return files.filter { file in
            file.kind == .audio && file.album == album && !taken.contains(file.url)
        }
    }

    /// Remembers what the app heard in some recordings.
    mutating func note(_ new: HeardRecordings) { heard.append(new) }

    /// Forgets a song and its files.
    ///
    /// - Parameters:
    ///   - origin: The MIDI file that the song had before the first choice.
    ///   - song: The files.
    mutating func drop(_ origin: URL, with song: SongFiles) {
        songs.removeAll { other in other.origin == origin }
        files.removeAll { file in ([song.midi] + song.recordings).contains(file.url) }
    }
}
