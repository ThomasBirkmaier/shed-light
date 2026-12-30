import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that the library loses nothing of a song, neither by a failure nor by a change while the song opens.
@Suite("Stored songs")
struct StoredSongTests {
    /// The number of bars of the song in the library.
    private static let bars: Int = 8
    /// The number of bars of its new version.
    private static let newBars: Int = 9
    /// The bytes of a file that the app cannot read.
    nonisolated private static let noise: [UInt8] = [1, 2, 3]

    /// The files of the test.
    private let folder: WorkFolder
    /// The library.
    private let shelf: SongShelf
    /// The only song of the library.
    private let song: LibrarySong.ID

    /// Takes one song into a library.
    init() async throws {
        folder = try WorkFolder()
        shelf = try SongShelf(store: FileStore(folder: folder.url.appending(path: "Store")))
        song = try await folder.importSong(keys: [], into: shelf)
    }

    /// Makes a new version of the song ready, in a tray that keeps its files.
    private func newVersion() async throws -> (draft: ImportDraft, tray: ImportTray) {
        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add([try folder.write(MIDIFile.bytes(bars: Self.newBars, keys: []), to: "Song.mid")])
        let draft: ImportDraft = try #require(tray.ready.first)
        #expect(draft.replaced?.id == song)
        return (draft, tray)
    }

    /// Makes it impossible to save the list of the songs.
    private func blockList() throws {
        try FileManager.default.removeItem(at: folder.url.appending(path: "Store/library.json"))
        // A file cannot take the place of a folder with content.
        try folder.write(Self.noise, to: "Store/library.json/file")
    }

    @Test("[SR-887067/AK-sy98] replaces no changes of the drummer that it cannot read")
    func keepsUnreadableRecord() async throws {
        let record: URL = try folder.write(Self.noise, to: "Store/songs/\(song.uuidString)/record.json")
        let (draft, tray): (ImportDraft, ImportTray) = try await newVersion()

        #expect(throws: (any Error).self) { try shelf.add(draft, drumMap: tray.drumMap) }

        #expect(try [UInt8](Data(contentsOf: record)) == Self.noise)
        #expect(try await folder.barCount(of: song) == Self.bars)
    }

    @Test("[SR-be3d20/AK-kqnt] keeps the drum map that a song gets while it is open")
    func keepsNewDrumMap() async throws {
        let opened: SongShelf.OpenedSong = try await shelf.open(song)
        let session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        let map: DrumMap = .generalMIDI.assigning(.china, toKey: 60)
        try shelf.setDrumMap(map, of: song)

        try shelf.save(session, of: song)

        #expect(try shelf.record(of: song).drumMap == map)
    }

    /// Gives the song a recording whose strokes nobody has looked for yet, as an older version of the app did.
    private func addUnmeasuredRecording() throws {
        let parts: PartFiles = try folder.writeParts()
        let files: SongFiles = .init(
            name: "Song",
            album: nil,
            midi: parts.score,
            audio: parts.band,
            drums: parts.drums
        )
        try FileStore(folder: folder.url.appending(path: "Store")).take(files, with: .new, for: song)
    }

    @Test(
        "[SR-be3d20/AK-kqnt] keeps a tempo that the drummer sets while the app opens the song again",
        arguments: [false, true]
    )
    func keepsTempoSetWhileOpening(isMeasuring: Bool) async throws {
        let first: SongShelf.OpenedSong = try await shelf.open(song)
        var session: PracticeSession = .init(song: first.song, record: first.record, settings: .standard)
        _ = session.handle(.stepTempo(-4))
        #expect(session.record.tempoRatio < 1)
        if isMeasuring {
            try addUnmeasuredRecording()
        }

        let opening: Task<SongShelf.OpenedSong, any Error> = .immediate { try await shelf.open(song) }
        try shelf.save(session, of: song)

        #expect(try await opening.value.record.tempoRatio == session.record.tempoRatio)
    }

    @Test("[SR-be3d20/AK-zw34] keeps the files of a song that stays in the list")
    func keepsFilesOfListedSong() async throws {
        try blockList()

        #expect(throws: (any Error).self) { try shelf.remove(song) }

        #expect(shelf.library.song(song) != nil)
        #expect(try await folder.barCount(of: song) == Self.bars)
    }

    @Test("[SR-be3d20/AK-zw34] keeps the picture of a song that the list still names")
    func keepsPicture() throws {
        let picture: UUID = try #require(try shelf.setPicture(Data(Self.noise), of: .song(song)))
        try blockList()

        #expect(throws: (any Error).self) { try shelf.setPicture(nil, of: .song(song)) }

        #expect(shelf.library.song(song)?.picture == picture)
        #expect(try shelf.picture(picture) == Data(Self.noise))
    }

    @Test("[SR-afbc2e/AK-pq85] leaves no picture behind that no list names")
    func leavesNoPicture() throws {
        try blockList()

        #expect(throws: (any Error).self) { try shelf.setPicture(Data(Self.noise), of: .song(song)) }

        let pictures: URL = folder.url.appending(path: "Store/pictures")
        let path: String = pictures.path(percentEncoded: false)
        let left: [String] = try FileManager.default.contentsOfDirectory(atPath: path)
        #expect(left.isEmpty)
    }

    @Test("[SR-afbc2e/AK-qzn9] leaves an album its own picture when the last song of another one moves in")
    func keepsPictureOfAlbum() throws {
        try shelf.change { library in
            library.move(song, toAlbumNamed: "One")
            _ = library.album(named: "Two")
        }
        let albums: [Album.ID] = shelf.library.albums.map(\.id)
        try shelf.setPicture(Data(Self.noise), of: .album(albums[0]))
        let picture: UUID = try #require(try shelf.setPicture(Data([4]), of: .album(albums[1])))

        try shelf.change { library in library.move(song, toAlbumNamed: "Two") }

        #expect(shelf.library.albums.map(\.picture) == [picture])
        #expect(try shelf.picture(picture) == Data([4]))
    }

    @Test("[SR-7c8327/AK-d7n4] measures a song from earlier times by its drums and not by the band")
    func measuresDrums() async throws {
        try addUnmeasuredRecording()

        #expect(try await shelf.open(song).record.placement.source == .measured)
    }

    @Test("[SR-d5da82/AK-wt88] gives no album the name of another one")
    func refusesUsedName() throws {
        try shelf.change { library in
            library.move(song, toAlbumNamed: "One")
            _ = library.album(named: "Two")
        }
        let second: Album = try #require(shelf.library.albums.last)

        #expect(throws: LibraryError.self) { try shelf.rename(second.id, to: "One") }

        #expect(shelf.library.albums.map(\.name) == ["One", "Two"])
    }

    @Test(
        "[SR-34f17a/AK-z0f4] keeps a memory of the folder that it cannot use",
        arguments: [noise, Array(#"{"files": [], "version": 99}"#.utf8)]
    )
    func keepsUnusableMemory(content: [UInt8]) throws {
        let memory: URL = try folder.write(content, to: "Store/folder.json")
        let store: FileStore = .init(folder: folder.url.appending(path: "Store"))

        #expect(throws: (any Error).self) { try FolderIntake(for: shelf, store: store, stage: TestStage()) }
        #expect(try [UInt8](Data(contentsOf: memory)) == content)
    }
}
