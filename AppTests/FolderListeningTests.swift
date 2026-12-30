import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks how the app joins files whose names do not fit.
@Suite("Songs from the folder that the app finds by listening")
struct FolderListeningTests {
    /// The beats with a stroke in the first song.
    private static let day: Set<Int> = [0, 1, 2, 4, 5, 8, 9, 10, 11, 14, 17, 19, 20, 22, 25, 26, 27, 30]
    /// The beats with a stroke in the second song.
    private static let night: Set<Int> = [0, 3, 6, 7, 12, 13, 15, 16, 18, 21, 23, 24, 28, 29, 31]

    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    @Test("[SR-93c4a4/AK-sv0j] joins each MIDI file with the recording that holds its strokes")
    func joinsByStrokes() async throws {
        try cloud.writeStrokes(on: Self.day, to: "Live/first.mid", "Live/Night.wav")
        try cloud.writeStrokes(on: Self.night, to: "Live/second.mid", "Live/Day.wav")

        try await cloud.sync()

        #expect(cloud.albums == ["Live": ["Day", "Night"]])
        #expect(cloud.keeper.waiting.isEmpty)
        #expect(cloud.keeper.problem == nil)
        let song: LibrarySong = try #require(cloud.songs.first { song in song.title == "Night" })
        #expect(try await cloud.shelf.open(song.id).song.score.notes.count == Self.day.count)
    }

    @Test("[SR-ca8487/AK-w418] [SR-fbd483/AK-mxbd] reads a damaged MIDI file beside a recording only once")
    func refusesDamagedScore() async throws {
        try cloud.write([1, 2, 3], to: "Notes.mid")
        try cloud.write(WAVFile.bytes(clicks: [1], duration: 16), to: "Take.wav")
        try await cloud.sync()
        #expect(cloud.keeper.waiting.map(\.reason) == [.refused, .noScore])
        #expect(cloud.keeper.problem == nil)

        try cloud.write(WAVFile.bytes(clicks: [2], duration: 12), to: "Thought.wav")
        var copies: Int = 0
        await cloud.keeper.take(try await cloud.look { copies += 1 })
        await cloud.keeper.finish()

        // The app only listens to the new recording.
        #expect(copies == 1)
        #expect(cloud.keeper.waiting.map(\.reason) == [.refused, .noScore, .noScore])
    }

    @Test("[SR-93c4a4/AK-f3h6] joins a file that comes while the app listens to the others")
    func joinsLateFile() async throws {
        let work: WorkFolder = try .init()
        let parts: PartFiles = try work.writeParts()
        try cloud.put(parts.score, as: "Notes.mid")
        try cloud.put(parts.drums, as: "Take 1.wav")

        try await cloud.sync(whileAdding: parts.band, as: "Take 2.wav")

        let song: LibrarySong = try #require(cloud.songs.first)
        #expect(cloud.songs.count == 1)
        #expect(cloud.shelf.hasDrumRecording(song.id))
        #expect(cloud.keeper.waiting.isEmpty)
    }

    @Test("[SR-93c4a4/AK-htkm] takes the drums and the song without them, and leaves the whole song aside")
    func leavesMixAside() async throws {
        let work: WorkFolder = try .init()
        let parts: PartFiles = try work.writeParts()
        try cloud.put(parts.score, as: "Notes.mid")
        try cloud.put(parts.mix, as: "Take 1.wav")
        try cloud.put(parts.drums, as: "Take 2.wav")
        try cloud.put(parts.band, as: "Take 3.wav")

        try await cloud.sync()

        let song: LibrarySong = try #require(cloud.songs.first)
        #expect(cloud.songs.map(\.title) == ["Take 3"])
        #expect(cloud.shelf.hasDrumRecording(song.id))
        #expect(cloud.keeper.waiting.map(\.place.path) == ["Take 1.wav"])
        #expect(cloud.keeper.waiting.map(\.reason) == [.surplus])
        #expect(cloud.keeper.unplaced.isEmpty)
    }

    @Test("[SR-93c4a4/AK-mx7d] takes no recording of everything for the drums, whatever its name says")
    func takesNoMixForDrums() async throws {
        let work: WorkFolder = try .init()
        let parts: PartFiles = try work.writeParts()
        try cloud.put(parts.score, as: "Notes.mid")
        try cloud.put(parts.mix, as: "Song Drums.wav")
        try cloud.put(parts.band, as: "Take 3.wav")

        try await cloud.sync()

        let song: LibrarySong = try #require(cloud.songs.first)
        #expect(cloud.songs.count == 1)
        #expect(!cloud.shelf.hasDrumRecording(song.id))
        #expect(cloud.keeper.waiting.map(\.place.path) == ["Song Drums.wav"])
    }

    @Test("[SR-93c4a4/AK-t8wt] listens to each recording once")
    func listensOnce() async throws {
        try cloud.writeStrokes(on: Self.day, to: "first.mid", "Day.wav", "Copy.wav")
        try cloud.writeStrokes(on: Self.night, to: "second.mid")
        var copies: Int = 0

        for _: Int in 0..<2 {
            await cloud.keeper.take(try await cloud.look { copies += 1 })
            await cloud.keeper.finish()
            // The app copies both MIDI files with each recording, and then those of the first song together.
            #expect(copies == 2 * (1 + 2) + 1 + 2)
        }

        #expect(cloud.songs.isEmpty)
        #expect(cloud.keeper.waiting.map(\.reason) == [.noScore, .noScore, .noRecording, .noRecording])
    }

    @Test("[SR-93c4a4/AK-kbpm] listens to no recording again after the next start")
    func remembersSound() async throws {
        try cloud.writeSong("Album/Song")
        try cloud.writeStrokes(on: Self.day, to: "first.mid", "Day one.wav", "Übung.wav")
        try cloud.writeStrokes(on: Self.night, to: "second.mid")
        // The three recordings of the last song share their sound.
        let work: WorkFolder = try .init()
        let parts: PartFiles = try work.writeParts()
        try cloud.put(parts.score, as: "Open/Notes.mid")
        try cloud.put(parts.mix, as: "Open/Take 1.wav")
        try cloud.put(parts.mix, as: "Open/Take 2.wav")
        try cloud.put(parts.drums, as: "Open/Take 3.wav")
        try cloud.write(WAVFile.bytes(clicks: [1], duration: 5), to: "Extra/Songs.wav")
        try await cloud.sync()
        #expect(cloud.songs.count == 1)
        #expect(!cloud.keeper.suggestions.isEmpty)
        #expect(try cloud.store.folderHearing()?.groups.count == 2)

        let stage: TestStage = .init()
        let keeper: FolderKeeper = try cloud.restart(on: stage)
        var copies: Int = 0
        await keeper.take(try await cloud.look { copies += 1 })
        await keeper.finish()

        #expect(copies == 0)
        #expect(keeper.waiting == cloud.keeper.waiting)
        #expect(keeper.suggestions == cloud.keeper.suggestions)
    }

    @Test("[SR-93c4a4/AK-fjbr] compares files again when they get another drum map")
    func listensWithNewDrumMap() async throws {
        try cloud.writeStrokes(on: Self.day, to: "first.mid", "Day.wav", "Copy.wav")
        try await cloud.sync()
        #expect(cloud.keeper.waiting.count == 3)
        try cloud.write([UInt8]("MAP_KeyMap_060 = 69".utf8), to: "Kit.AD2Map")

        var copies: Int = 0
        await cloud.keeper.take(try await cloud.look { copies += 1 })
        await cloud.keeper.finish()

        // The app copies the drum map, the MIDI file with each recording, and then these three files together.
        #expect(copies == 1 + 2 * 2 + 1 + 2)
    }
}
