import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that the app leaves the files of the drummer as they are.
@Suite("Files of the drummer")
struct OwnFilesTests {
    @Test("[SR-d10d40/AK-by1b] leaves the files that the drummer chooses unchanged")
    func leavesChosenFiles() async throws {
        let folder: WorkFolder = try .init()
        let shelf: SongShelf = try .init(store: FileStore(folder: folder.url.appending(path: "Store")))
        let song: URL = try folder.writeSong("Mine/Song", lateBy: 1)
        let files: [URL] = ["mid", "wav"].map(song.appendingPathExtension)
        let contents: [Data] = try files.map { file in try Data(contentsOf: file) }

        let tray: ImportTray = folder.tray(for: shelf)
        await tray.add(files)
        _ = try shelf.add(try #require(tray.ready.first), drumMap: tray.drumMap)

        #expect(shelf.library.songs.count == 1)
        #expect(try files.map { file in try Data(contentsOf: file) } == contents)
    }

    @Test("[SR-d10d40/AK-fb4n] leaves the files in the folder unchanged whatever becomes of their song")
    func leavesFolder() async throws {
        let cloud: CloudRehearsal = try .init()
        try cloud.writeSong("Album/Song")
        // The time of the file is later than that of all that the app could write now.
        try cloud.export(MIDIFile.bytes(bars: 8, keys: []), to: "Album/Song.mid")
        try await cloud.sync()
        let files: Set<FolderFile> = Set(try await cloud.look().files)
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)

        try cloud.shelf.change { library in
            library.rename(song: song, to: "Mine")
            library.move(song, toAlbumNamed: "Another")
        }
        try await cloud.sync()
        #expect(cloud.albums == ["Another": ["Mine"]])
        try cloud.shelf.remove(song)
        await cloud.keeper.leaveOut(song)
        try await cloud.sync()

        #expect(cloud.songs.isEmpty)
        #expect(files.count == 2)
        #expect(Set(try await cloud.look().files) == files)
    }
}
