import Testing

@testable import SongFolder

/// Checks which files in the folder become new songs.
@Suite("New songs from the folder")
struct NewSongTests {
    @Test("[SR-0cb152/AK-h6j5] [SR-0cb152/AK-f4rn] makes one song of the files of a folder, and only once")
    func takesSong() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/Song.mid", "Album/Song Drums.mp3", "Album/Song wo Drums.mp3")

        let change: SongChange = try #require(folder.plan.changes.first)
        #expect(change.song == nil)
        #expect(change.name == "Song")
        #expect(change.album == "Album")

        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Album/Song.mid", "Album/Song wo Drums.mp3", "Album/Song Drums.mp3"]])
        #expect(folder.sync() == 0)
        #expect(folder.waiting.isEmpty)
    }

    @Test("[SR-632eae/AK-pgpy] names a recording of everything as needless next to the band and the drums")
    func leavesMix() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song Drums.mp3", "Song wo click.mp3", "Song wo Drums.mp3")
        #expect(folder.waiting == ["Song wo click.mp3": .surplus])

        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Song wo Drums.mp3", "Song Drums.mp3"]])
        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Song wo click.mp3": .surplus])
    }

    @Test("[SR-0cb152/AK-hd97] takes no recording of everything for the drums beside a playback")
    func leavesMixBesidePlayback() throws {
        var folder: TestFolder = .init()
        try folder.write("Song/Song.mid", "Song/Song.mp3", "Song/Playback.mp3")
        folder.sync()

        #expect(folder.songs == [["Song/Song.mid", "Song/Playback.mp3", nil]])
        #expect(folder.waiting == ["Song/Song.mp3": .surplus])
        #expect(folder.sync() == 0)
    }

    @Test("[SR-0cb152/AK-nwbr] makes a song of each folder in an album")
    func takesFolders() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/One/Song.mid", "Album/One/Song.wav", "Album/Two/Drums.mid")
        try folder.write("Album/Two/Song.wav")

        #expect(folder.plan.changes.map(\.album) == ["Album", "Album"])
        folder.sync()
        #expect(
            folder.songs == [
                ["Album/One/Song.mid", "Album/One/Song.wav", nil],
                ["Album/Two/Drums.mid", "Album/Two/Song.wav", nil]
            ]
        )
    }

    @Test("[SR-0cb152/AK-jkkk] takes a song at the top without an album")
    func takesSingle() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.wav")

        #expect(folder.plan.changes.map(\.album) == [nil])
        #expect(folder.plan.changes.map(\.name) == ["Song"])
    }

    @Test("[SR-0cb152/AK-x2dt] keeps the files of two songs in an album apart")
    func takesAlbum() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/Two.wav", "Album/One Drums.wav", "Album/One.mid", "Album/Two Drums.wav")
        try folder.write("Album/One.wav", "Album/Two.mid")

        #expect(folder.sync() == 2)
        #expect(
            folder.songs == [
                ["Album/One.mid", "Album/One.wav", "Album/One Drums.wav"],
                ["Album/Two.mid", "Album/Two.wav", "Album/Two Drums.wav"]
            ]
        )
    }

    @Test(
        "[SR-0cb152/AK-ph5f] [SR-fbd483/AK-hxg7] leaves a file without its partner and says what is missing")
    func waitsForPartner() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/One.mid", "Other/Two.wav")

        #expect(folder.sync() == 0)
        #expect(folder.waiting == ["Album/One.mid": .noRecording, "Other/Two.wav": .noScore])
        #expect(folder.plan.missing.isEmpty)
    }

    @Test("[SR-0cb152/AK-bhxb] [SR-fbd483/AK-nhrq] waits until all files of a song are on the iPhone")
    func waitsForContent() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.wav")
        try folder.announce("Song Drums.wav")

        #expect(folder.sync() == 0)
        #expect(folder.plan.missing.map(\.path) == ["Song Drums.wav"])
        #expect(folder.waiting == ["Song Drums.wav": .loading, "Song.mid": .loading, "Song.wav": .loading])

        try folder.fetch("Song Drums.wav")
        #expect(folder.sync() == 1)
        #expect(folder.songs == [["Song.mid", "Song.wav", "Song Drums.wav"]])
    }

    @Test("[SR-0cb152/AK-x2dt] does not take the first file of the next song for the drums of the last one")
    func keepsNextSongApart() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/One.mid", "Album/One.mp3", "Album/Two Drums.mp3", "Album/Drums.mp3")
        folder.sync()

        #expect(folder.songs == [["Album/One.mid", "Album/One.mp3", nil]])
        #expect(folder.waiting == ["Album/Two Drums.mp3": .noScore, "Album/Drums.mp3": .noScore])
    }

    @Test(
        "[SR-0cb152/AK-djvb] never joins files with other names because they are alone",
        arguments: [
            ["Inst 1.mid", "Night.mp3"], ["Inst 1.mid", "Night.mp3", "Day.mp3"],
            ["Inst 1.mid", "Night.mp3", "Night Drums.mp3"], ["Album/Inst 1.mid", "Album/Night.mp3"],
            ["Album/One/Inst 1.mid", "Album/One/Night.mp3"]
        ]
    )
    func leavesStrangers(paths: [String]) throws {
        var folder: TestFolder = .init()
        for path: String in paths {
            try folder.write(path)
        }

        #expect(folder.sync() == 0)
        #expect(folder.waiting.count == paths.count)
        #expect(folder.waiting[paths[0]] == .noRecording)
        #expect(folder.waiting[paths[1]] == .noScore)

        // The app listens to them and finds the strokes in none of them.
        let sounds: [(String, Sound)] = paths.dropFirst().map { path in (path, Sound()) }
        try folder.listen(to: Dictionary(uniqueKeysWithValues: sounds))
        #expect(folder.sync() == 0)
    }

    @Test("[SR-fbbd81/AK-f8pd] joins a recording whose name says only the part with the only song beside it")
    func joinsNamelessRecording() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/One.mid", "Album/One.mp3", "Album/Drums.mp3", "Other/Drums.mid")
        try folder.write("Other/Band.mp3", "Other/Drums.mp3")
        folder.sync()

        #expect(
            folder.songs == [
                ["Album/One.mid", "Album/One.mp3", "Album/Drums.mp3"],
                ["Other/Drums.mid", "Other/Band.mp3", "Other/Drums.mp3"]
            ]
        )
    }

    @Test(
        "[SR-0cb152/AK-x2dt] ends with the same songs in whatever order they and their files arrive",
        arguments: 0..<200
    )
    func takesAnyOrder(seed: UInt64) throws {
        var dice: Dice = .init(seed: seed)
        // An album can also stand in a folder with the name of the band.
        let album: String = Bool.random(using: &dice) ? "Album" : "Band/Album"
        let songs: [[String]] = [
            ["One.mid", "One wo Drums.mp3", "One Drums.mp3"], ["Three.mid", "Three.wav"],
            ["Two.mid", "Two.mp3", "Two Drums.mp3"]
        ]
        var folder: TestFolder = .init()
        let isMixed: Bool = .random(using: &dice)
        let inTurn: [String] = songs.shuffled(using: &dice).flatMap { names in names.shuffled(using: &dice) }
        for name: String in isMixed ? inTurn.shuffled(using: &dice) : inTurn {
            try folder.announce("\(album)/\(name)")
            if Bool.random(using: &dice) {
                try folder.fetch("\(album)/\(name)")
            }
            if Bool.random(using: &dice) {
                _ = folder.follow()
                folder.sync()
            }
        }
        for name: String in songs.joined().shuffled(using: &dice) {
            try folder.fetch("\(album)/\(name)")
            folder.sync()
        }

        #expect(folder.sync() == 0)
        #expect(folder.waiting.isEmpty)
        let paths: [[String]] = songs.map { names in names.map { name in "\(album)/\(name)" } }
        #expect(folder.songs.map { files in files.compactMap(\.self) } == paths)
    }
}
