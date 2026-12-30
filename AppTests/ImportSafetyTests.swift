import Foundation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that the import keeps the files and the choices of the drummer.
@Suite("Files and choices of the drummer")
struct ImportSafetyTests {
    @Test("[SR-34a996] takes files out of the inbox and leaves those at other places alone")
    func clearsInbox() async throws {
        let folder: WorkFolder = try .init()
        let bytes: [UInt8] = MIDIFile.bytes(bars: 1, keys: [])
        let (own, sent): (URL, URL) = (
            try folder.write(bytes, to: "Mine/Song.mid"), try folder.write(bytes, to: "Inbox/Song.mid")
        )
        let collector: FileCollector = .init(
            folder: folder.url.appending(path: "Copies", directoryHint: .isDirectory),
            inbox: folder.url.appending(path: "Inbox", directoryHint: .isDirectory)
        )

        let harvest: FileCollector.Harvest = await collector.collect([own, sent])

        #expect(harvest.files.count == 2)
        #expect(FileManager.default.fileExists(atPath: own.path(percentEncoded: false)))
        #expect(!FileManager.default.fileExists(atPath: sent.path(percentEncoded: false)))
    }

    @Test("[SR-887067/AK-qfrw] keeps the choice of a song of its own when another file comes")
    func keepsOwnSong() async throws {
        let desk: ImportDesk = try await .init()
        await desk.tray.add([try desk.score("Alpha")])
        let first: ImportDraft = try #require(desk.tray.drafts.first)
        #expect(first.replaced?.title == "Alpha")
        await desk.tray.setReplacesEarlier(false, for: first)

        await desk.tray.add([try desk.record("Alpha", clicks: 3)])

        #expect(desk.tray.drafts.count == 1)
        #expect(desk.tray.drafts.first?.files.audio != nil)
        #expect(desk.tray.drafts.first?.replaced == nil)
    }

    @Test("[SR-ed4576] brings no song back that has left the tray when another file comes")
    func forgetsTakenSong() async throws {
        let desk: ImportDesk = try await .init()
        await desk.tray.add([try desk.score("Gamma"), try desk.score("Delta")])
        #expect(desk.tray.drafts.count == 2)
        desk.tray.drop(try #require(desk.tray.drafts.first))
        let left: [String] = desk.tray.drafts.map(\.title)

        await desk.tray.add([try desk.score("Epsilon")])

        #expect(Set(desk.tray.drafts.map(\.title)) == Set(left + ["Epsilon"]))
    }

    @Test("takes a new drum map for the keys that the drummer has given a drum before")
    func takesNewDrumMap() async throws {
        let key: UInt8 = 60
        let desk: ImportDesk = try await .init()
        await desk.tray.add([try desk.folder.write(MIDIFile.bytes(bars: 1, keys: [key]), to: "Gamma.mid")])
        await desk.tray.assign(.china, toKey: key)
        #expect(desk.tray.drumMap.instruments[key] == .china)

        await desk.tray.add([try desk.folder.write(Array("MAP_KeyMap_060 = 38".utf8), to: "Kit.AD2Map")])

        #expect(desk.tray.drumMap.instruments[key] != nil)
        #expect(desk.tray.drumMap.instruments[key] != .china)
    }
}
