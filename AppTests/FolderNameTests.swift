import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that the library shows the names that the files in the folder in iCloud Drive have now.
@Suite("Names of the files in the folder")
struct FolderNameTests {
    /// The number of bars of each song.
    private static let bars: Int = 8
    /// The endings of the names of the files of a song.
    private static let endings: [String] = [".mid", ".wav"]

    /// The folder and the library.
    private let cloud: CloudRehearsal

    /// Prepares an empty folder and an empty library.
    init() throws {
        cloud = try CloudRehearsal()
    }

    @Test("[SR-24dfa5/AK-jcbb] shows the new names of all files of a song, also as its title")
    func followsNames() async throws {
        try cloud.writeSong("Moon")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let opened: SongShelf.OpenedSong = try await cloud.shelf.open(song)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(.addSectionStart(opened.song.practiceBars[1].range.lowerBound, name: "Break"))
        try cloud.shelf.save(session, of: song)

        try rename("Moon", to: "Luna", Self.endings)
        try await cloud.sync()

        #expect(cloud.songs.map(\.id) == [song])
        #expect(cloud.songs.map(\.title) == ["Luna"])
        #expect(cloud.songs.map(\.fileName) == ["Luna"])
        #expect(try names(of: song) == ["Luna.wav", "Luna.mid"])
        #expect(try cloud.shelf.record(of: song).edits.addedMarkers.count == 1)
    }

    @Test("[SR-24dfa5/AK-dfb6] keeps the section of each song when names go on from one song to the next")
    func followsShiftedNames() async throws {
        let newBars: Int = 12
        try cloud.writeSong("Take 1")
        try cloud.writeScore("Take 2.mid", bars: newBars, keys: [])
        try cloud.write(WAVFile.bytes(clicks: [1], duration: 14), to: "Take 2.wav")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Take 2" }?.id)
        let opened: SongShelf.OpenedSong = try await cloud.shelf.open(song)
        var session: PracticeSession = .init(song: opened.song, record: opened.record, settings: .standard)
        _ = session.handle(.addSectionStart(opened.song.practiceBars[2].range.lowerBound, name: "Break"))
        try cloud.shelf.save(session, of: song)

        try rename("Take 2", to: "Take 3", Self.endings)
        try rename("Take 1", to: "Take 2", Self.endings)
        try await cloud.sync()

        #expect(Set(cloud.songs.map(\.title)) == ["Take 2", "Take 3"])
        #expect(cloud.shelf.library.song(song)?.title == "Take 3")
        #expect(try cloud.shelf.record(of: song).edits.addedMarkers.count == 1)
        #expect(try await cloud.shelf.open(song).song.practiceBars.count == newBars)
    }

    @Test("[SR-24dfa5/AK-gyg1] keeps the files of a song that swaps names with one that goes during music")
    func keepsFilesBesideDeletedSong() async throws {
        let newBars: Int = 12
        try cloud.writeSong("Moon")
        try cloud.writeScore("Luna.mid", bars: newBars, keys: [])
        try cloud.write(WAVFile.bytes(clicks: [1], duration: 14), to: "Luna.wav")
        try await cloud.sync()
        let moon: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Moon" }?.id)
        let luna: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Luna" }?.id)
        try await cloud.practice(luna)

        try rename("Moon", to: "Between", Self.endings)
        try rename("Luna", to: "Moon", Self.endings)
        try rename("Between", to: "Luna", Self.endings)
        cloud.stage.isPlaying = true
        await cloud.keeper.take(try await cloud.look())
        try cloud.shelf.remove(moon)
        await cloud.keeper.leaveOut(moon)
        cloud.stage.isPlaying = false
        await cloud.keeper.finish()

        #expect(cloud.songs.map(\.title) == ["Moon"])
        #expect(try await cloud.barCount() == newBars)
        #expect(try await cloud.isPracticed(luna))
        #expect(cloud.keeper.waiting.map(\.reason) == [.deleted, .deleted])
    }

    @Test("[SR-24dfa5/AK-czn1] takes a new export for a song that got its files back just before")
    func takesExportAfterDeletion() async throws {
        let newBars: Int = 13
        try cloud.writeSong("Old")
        try cloud.writeScore("Moon.mid", bars: 12, keys: [])
        try cloud.write(WAVFile.bytes(clicks: [1], duration: 14), to: "Moon.wav")
        try await cloud.sync()
        let old: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Old" }?.id)
        let moon: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Moon" }?.id)
        try await cloud.practice(moon)
        for ending: String in Self.endings {
            try cloud.remove("Old\(ending)")
        }
        try rename("Moon", to: "Old", Self.endings)
        try await cloud.sync()

        try cloud.shelf.remove(old)
        await cloud.keeper.leaveOut(old)
        await cloud.keeper.finish()
        #expect(cloud.songs.map(\.title) == ["Old"])
        #expect(try await cloud.isPracticed(moon))
        try cloud.export(MIDIFile.bytes(bars: newBars, keys: []), to: "Old.mid")
        try cloud.export(WAVFile.bytes(clicks: [1], duration: 15), to: "Old.wav")
        try await cloud.sync()

        #expect(cloud.songs.map(\.id) == [moon])
        #expect(try await cloud.barCount() == newBars)
    }

    @Test("[SR-24dfa5/AK-m58w] keeps the title until the last file has another name")
    func waitsForLastName() async throws {
        try cloud.writeSong("Live/Moon")
        try cloud.writeSong("Live/Luna")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Moon" }?.id)

        try cloud.move("Live/Moon.mid", to: "Live/Moon final.mid")
        try await cloud.sync()
        #expect(cloud.shelf.library.song(song)?.title == "Moon")
        #expect(try names(of: song) == ["Moon.wav", "Moon final.mid"])

        try cloud.move("Live/Moon.wav", to: "Live/Moon final.wav")
        try await cloud.sync()
        #expect(cloud.shelf.library.song(song)?.title == "Moon final")
        #expect(cloud.songs.count == 2)
    }

    @Test("[SR-24dfa5/AK-ty4z] keeps the titles from the drummer and from a recording")
    func keepsTitles() async throws {
        try cloud.writeSong("Moon")
        try cloud.write(MP3File.bytes(title: "Star", album: "", track: "1"), to: "Sun.mp3")
        try cloud.writeScore("Sun.mid", bars: Self.bars, keys: [])
        try await cloud.sync()
        let moon: LibrarySong.ID = try #require(cloud.songs.first { song in song.title == "Moon" }?.id)
        try cloud.shelf.change { library in library.rename(song: moon, to: "Mine") }

        // The app cannot tell files of the same size and time apart that get other names at once.
        try rename("Moon", to: "Luna", Self.endings)
        try await cloud.sync()
        try rename("Sun", to: "Sol", [".mid", ".mp3"])
        try await cloud.sync()

        #expect(Set(cloud.songs.map(\.title)) == ["Mine", "Star"])
        #expect(Set(cloud.songs.map(\.fileName)) == ["Luna", "Sol"])
    }

    @Test("[SR-24dfa5/AK-xwdp] corrects the names from earlier times at the first look")
    func correctsOldNames() async throws {
        try cloud.writeSong("Moon")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try rename("Moon", to: "Luna", Self.endings)
        try await cloud.sync()
        // An earlier version of the app followed the files, but not their names.
        try cloud.shelf.change { library in library.renameFiles(of: song, to: "Moon", hasOwnTitle: false) }
        try cloud.store.save(FileNames([.band: "Moon.wav", .score: "Moon.mid"]), of: song)
        try await cloud.sync()
        #expect(cloud.songs.map(\.title) == ["Moon"])

        let keeper: FolderKeeper = .init(
            intake: try FolderIntake(for: cloud.shelf, store: cloud.store, stage: cloud.stage)
        )
        await keeper.take(try await cloud.look())
        await keeper.finish()

        #expect(cloud.songs.map(\.title) == ["Luna"])
        #expect(try names(of: song) == ["Luna.wav", "Luna.mid"])
    }

    @Test("[SR-24dfa5/AK-kv57] keeps the name of a file from elsewhere")
    func keepsNameFromElsewhere() async throws {
        try cloud.writeSong("Moon")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        try await cloud.replaceRecording(of: song, withFileNamed: "Other")
        #expect(try names(of: song) == ["Other.wav", "Moon.mid"])

        try rename("Moon", to: "Luna", Self.endings)
        try await cloud.sync()

        #expect(try names(of: song) == ["Other.wav", "Luna.mid"])
        #expect(cloud.songs.map(\.title) == ["Luna"])
    }

    @Test("[SR-24dfa5/AK-kv57] keeps the name of a file that replaces another one while the app compares it")
    func keepsNameOfNewestFile() async throws {
        try cloud.writeSong("Moon")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)
        let known: FileNames = .init(try cloud.shelf.files(of: song).originalNames)
        try await cloud.replaceRecording(of: song, withFileNamed: "Other")

        try await cloud.shelf.take([.band: "Luna.wav", .score: "Luna.mid"], insteadOf: known, for: song)

        #expect(try names(of: song) == ["Other.wav", "Luna.mid"])
    }

    @Test("[SR-24dfa5/AK-wcdz] gives a song its new name also if one file comes as a new export")
    func followsNewExport() async throws {
        try cloud.writeSong("Moon")
        try await cloud.sync()
        let song: LibrarySong.ID = try #require(cloud.songs.first?.id)

        try cloud.move("Moon.mid", to: "Luna.mid")
        try cloud.remove("Moon.wav")
        try cloud.export(WAVFile.bytes(of: WAVFile.samples(ofNoise: 1)), to: "Luna.wav")
        try await cloud.sync()

        #expect(cloud.songs.map(\.id) == [song])
        #expect(cloud.songs.map(\.title) == ["Luna"])
        #expect(cloud.songs.map(\.fileName) == ["Luna"])

        try rename("Luna", to: "Sol", Self.endings)
        try await cloud.sync()
        #expect(cloud.songs.map(\.title) == ["Sol"])
    }

    @Test("[SR-24dfa5/AK-ywx1] asks iCloud for files with other names that are not on the iPhone")
    func fetchesFiles() async throws {
        try cloud.writeSong("Moon")
        try await cloud.sync()
        try rename("Moon", to: "Luna", Self.endings)

        var fetched: Set<String> = []
        await cloud.keeper.take(
            try await cloud.lookWithoutFiles { places in fetched.formUnion(places.map(\.fileName)) }
        )
        await cloud.keeper.finish()
        #expect(fetched == ["Luna.mid", "Luna.wav"])
        #expect(cloud.songs.map(\.title) == ["Moon"])

        try await cloud.sync()
        #expect(cloud.songs.map(\.title) == ["Luna"])
    }

    /// Returns the names that the app shows for the recording and the notes of a song.
    private func names(of song: LibrarySong.ID) throws -> [String] {
        let files: SongFiles = try cloud.shelf.files(of: song)
        return [SongPart.band, .score].compactMap(files.fileName)
    }

    /// Gives the files of a song in the folder another name.
    private func rename(_ name: String, to other: String, _ endings: [String]) throws {
        for ending: String in endings {
            try cloud.move(name + ending, to: other + ending)
        }
    }
}
