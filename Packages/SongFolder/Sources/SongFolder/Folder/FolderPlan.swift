public import struct Foundation.UUID

/// Says what the library should take from the folder now, and what has to wait.
///
/// It never asks to delete anything: a file that is missing in the folder changes nothing in the library.
public struct FolderPlan: Sendable {
    /// The changes of songs whose files are all on the iPhone.
    public let changes: [SongChange]
    /// The new drum maps that are on the iPhone, those of outer folders first.
    ///
    /// A drum map at the top holds for all songs, one in a folder for the songs in this folder.
    public let drumMaps: [FolderFile]
    /// The files that the iPhone should fetch.
    public let missing: [FilePlace]
    /// The files that are not in the library, in the order of their paths.
    public let waiting: [WaitingFile]
    /// The files on the iPhone that belong together in a way that their names do not say.
    public let puzzles: [PuzzlingFiles]
    /// The files that belong to no song, in the order of their paths.
    public let unplaced: [FolderFile]
    /// The files that the drummer can give to a song: those without one, and those that their song does not use.
    public let choosable: [FolderFile]
    /// What the drummer decided and the library does not have yet.
    public let decisions: [SongChange]

    /// The files that a song does not need because it uses a better one, by the song.
    let needless: [UUID: [FileOffer]]

    /// Compares the folder with what the library took from it.
    ///
    /// - Parameters:
    ///   - files: All files in the folder.
    ///   - memory: What the library took.
    ///   - songs: The songs of the library.
    ///   - decisions: What the drummer decided, whatever the names of the files say.
    ///   - matches: What the app found by what the files hold.
    public init(
        _ files: [FolderFile],
        memory: FolderMemory,
        songs: Set<UUID>,
        decisions: [SongChange],
        matches: [SongChange]
    ) {
        let sorter: FolderSorter = .init(
            files,
            memory: memory,
            songs: songs,
            decisions: decisions,
            matches: matches
        )
        let reasons: [FilePlace: WaitingFile.Reason] = .init(
            uniqueKeysWithValues: sorter.waiting.map { file in (file.place, file.reason) }
        )
        choosable = files.filter { file in reasons[file.place]?.isChoosable == true }
            .sorted { first, second in FilePlace.areInOrder(first.place, second.place) }
        unplaced = choosable.filter { file in reasons[file.place]?.isOpen == true }
        // The song of an older file is known, so it makes no new one.
        let open: [PuzzlingFiles] = PuzzlingFiles.all(
            in: unplaced.filter { file in reasons[file.place] != .older }
        )
        let new: [FolderFile] = Self.newDrumMaps(in: files, memory: memory)
        let late: [FolderFile] = sorter.changes.filter { change in !change.isHere }.flatMap(\.files.values)
        changes = sorter.changes.filter(\.isHere)
        needless = sorter.needless
        self.decisions = sorter.decisions
        drumMaps = new.filter(\.isHere)
        puzzles = open.filter { puzzle in puzzle.files.allSatisfy(\.isHere) }
        missing = (late + new + unplaced).filter { file in !file.isHere }
            .map(\.place)
            .sorted(by: FilePlace.areInOrder)
        waiting =
            (sorter.waiting
            + (late + new.filter { file in !file.isHere }).map { file in
                WaitingFile(place: file.place, reason: .loading)
            }
            + files.filter(memory.refuses).map { file in WaitingFile(place: file.place, reason: .refused) })
            .sorted { first, second in FilePlace.areInOrder(first.place, second.place) }
    }

    /// Finds the drum maps that the library has to take: the newest one of each folder that the app can read, if it is
    /// new.
    ///
    /// A drum map that the library took still counts if it is missing in the list or its last version is damaged, so
    /// that the songs never fall back to an older one.
    private static func newDrumMaps(in files: [FolderFile], memory: FolderMemory) -> [FolderFile] {
        let maps: [FolderFile] = files.filter { file in file.kind == .drumMap && !memory.refuses(file) }
        let choices: Set<FilePlace> = .init(maps.map(\.place))
        var taken: [String: Int] = [:]
        for (place, entry): (FilePlace, FolderMemory.Entry) in memory.entries
        where entry.kind == .drumMap && !choices.contains(place) {
            taken[place.folder] = max(taken[place.folder] ?? .min, entry.lastReadSecond ?? .min)
        }
        return Dictionary(grouping: maps, by: \.place.folder)
            .compactMap { _, maps in maps.max(by: FolderFile.isOlder) }
            .filter { map in
                memory.entries[map.place]?.version != map.version
                    && map.version.second > taken[map.place.folder] ?? .min
            }
            .sorted { first, second in
                (first.place.folders.count, first.place.path) < (
                    second.place.folders.count, second.place.path
                )
            }
    }
}
