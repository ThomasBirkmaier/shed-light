import Foundation
import PracticeCore
import SongFolder

/// Keeps the names in the library like those in the folder.
extension FolderIntake {
    /// The new names of some files of a song.
    private struct Renaming {
        /// The song.
        let song: LibrarySong.ID
        /// The names of the files that the library knows.
        let known: FileNames
        /// The new names, by what the files are for the song.
        let names: [SongPart: String]

        /// Tells whether another song still has one of the new names.
        func waits(for other: Self) -> Bool {
            song != other.song && !Set(names.values).isDisjoint(with: other.known.byPart.values)
        }
    }

    /// Tells whether a file has the same content as at least one of some others.
    @concurrent
    nonisolated private static func holds(_ file: URL, oneOf others: [URL]) async -> Bool {
        others.contains(where: file.hasContent)
    }

    /// Finds the files of all songs that the drummer has renamed, and takes the new names into the library.
    ///
    /// It has nothing to do after the first look, until the drummer renames or moves a file.
    ///
    /// - Parameter look: The content of the folder.
    /// - Throws: The error of a store that is full.
    func followNames(in look: FolderLook) async throws {
        guard !hasNames else {
            return
        }
        var late: [FilePlace] = []
        var renamings: [Renaming] = []
        for song: LibrarySong.ID in shelf.library.songs.map(\.id) {
            guard let kept: SongFiles = try? shelf.files(of: song) else {
                continue
            }
            let known: FileNames = .init(kept.originalNames)
            // A file with another size is not the one that the library has.
            let others: [SongPart: FolderFile] = memory.filesWithOtherNames(
                of: song,
                than: known,
                in: look.files
            )
            let files: [SongPart: FolderFile] = others.filter { part, file in
                kept.file(for: part)?.byteCount == file.version.size
            }
            late += files.values.filter { file in !file.isHere }.map(\.place)
            let names: [SongPart: String] = await newNames(of: files, for: kept, in: look)
            if !names.isEmpty {
                renamings.append(Renaming(song: song, known: known, names: names))
            }
        }
        while !renamings.isEmpty {
            // A song can get the name that another one gives up, so this other one comes first.
            let first: Int? = renamings.firstIndex { next in !renamings.contains(where: next.waits) }
            let next: Renaming = renamings.remove(at: first ?? 0)
            try await shelf.take(next.names, insteadOf: next.known, for: next.song)
        }
        // The system takes files off the iPhone to make room. Another look comes as soon as they are back.
        await look.source.fetch(late)
        hasNames = late.isEmpty
    }

    /// Gives a song that has taken new files their name, if none of its files has the old one any more.
    ///
    /// The drummer can rename one file of a song and export the other one again under the new name. A song to which the
    /// drummer has given the files by hand keeps its name.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - old: The names of its files until now.
    ///   - recordedTitle: The title that its recording named until now, or nothing.
    /// - Throws: The error of a store that is full.
    func followNames(of song: LibrarySong.ID, after old: FileNames, recordedTitle: String?) throws {
        if !decisions.contains(where: { decision in decision.song == song }) {
            let new: FileNames = .init(try shelf.files(of: song).originalNames)
            try shelf.follow(new, after: old, for: song, recordedTitle: recordedTitle)
        }
    }

    /// Reads the title that the recording of a song names, or returns nothing without a song or a title.
    func recordedTitle(of song: EarlierVersion?) async -> String? {
        guard let song: EarlierVersion else {
            return nil
        }
        return await shelf.tags(of: song.id).title
    }

    /// Compares files that have another name in the library with those there.
    ///
    /// - Parameters:
    ///   - files: The files in the folder, by what they are for the song.
    ///   - kept: The files in the library.
    ///   - look: The content of the folder.
    /// - Returns: The names of the files that hold the same as in the library.
    private func newNames(
        of files: [SongPart: FolderFile],
        for kept: SongFiles,
        in look: FolderLook
    ) async -> [SongPart: String] {
        var names: [SongPart: String] = [:]
        for (part, file): (SongPart, FolderFile) in files where file.isHere {
            guard let old: URL = kept.file(for: part) else {
                continue
            }
            // A file that changes in this moment comes in as a new version.
            let isSame: Bool =
                (try? await look.withCopies(of: [file]) { copies in await Self.holds(old, oneOf: copies) })
                ?? false
            if isSame {
                names[part] = file.place.fileName
            }
        }
        return names
    }
}
