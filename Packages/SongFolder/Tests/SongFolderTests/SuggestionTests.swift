import Testing

import struct Foundation.UUID

@testable import SongFolder

/// Checks which songs the app suggests for files that it cannot place for sure.
@Suite("Suggestions for files without a song")
struct SuggestionTests {
    /// The length of the first song in seconds.
    private static let length: Double = 200
    /// The length of the second song in seconds.
    private static let otherLength: Double = 250

    /// Two songs of the library.
    private let songs: [KnownSong] = [
        KnownSong(
            id: UUID(),
            names: ["Fallen Leaves", "Leaves wo click"],
            duration: Self.length,
            hasDrums: false
        ),
        KnownSong(id: UUID(), names: ["Winter Night"], duration: Self.otherLength, hasDrums: false)
    ]

    /// Returns the suggestions for all files that belong to no song, with the paths of the files.
    ///
    /// - Parameters:
    ///   - folder: The folder.
    ///   - songs: The songs of the library.
    ///   - facts: What the app heard in the recordings, by their paths.
    /// - Returns: The identity of the song and the paths by the parts.
    private static func suggestions(
        in folder: TestFolder,
        for songs: [KnownSong],
        hearing facts: [String: RecordingFacts]
    ) -> [Suggestion] {
        let files: [FolderFile] = folder.plan.unplaced
        let known: [(FolderFile, RecordingFacts)] = files.compactMap { file in
            facts[file.place.path].map { known in (file, known) }
        }
        return SuggestionFinder(songs: songs, facts: Dictionary(uniqueKeysWithValues: known))
            .suggestions(for: files)
            .map { change in Suggestion(song: change.song, files: change.files.mapValues(\.place.path)) }
    }

    @Test("[SR-9930eb/AK-tw7r] suggests the song with the length of the recording")
    func suggestsByLength() throws {
        var folder: TestFolder = .init()
        try folder.write("Bounce 3 Drums.mp3", "Bounce 3.mp3", "Else.mp3")

        let suggestions: [Suggestion] = Self.suggestions(
            in: folder,
            for: songs,
            hearing: [
                "Bounce 3 Drums.mp3": RecordingFacts(duration: Self.length, title: nil, scores: []),
                "Bounce 3.mp3": RecordingFacts(duration: Self.length, title: nil, scores: []),
                "Else.mp3": RecordingFacts(duration: 1, title: "Winter Night", scores: [])
            ]
        )

        #expect(
            suggestions == [
                Suggestion(song: songs[0].id, files: [.band: "Bounce 3.mp3", .drums: "Bounce 3 Drums.mp3"]),
                Suggestion(song: songs[1].id, files: [.band: "Else.mp3"])
            ]
        )
    }

    @Test("[SR-9930eb/AK-jy8p] suggests no recording that can hold the drums a second time")
    func suggestsNoSecondDrums() throws {
        var folder: TestFolder = .init()
        try folder.write("Bounce 1.mp3", "Bounce 2 no drums.mp3", "winternight.mp3")
        let song: KnownSong = .init(
            id: UUID(),
            names: ["Winter Night"],
            duration: Self.length,
            hasDrums: true
        )
        let facts: RecordingFacts = .init(duration: Self.length, title: "Winter Night", scores: [])

        for (path, files): (String, [[SongPart: String]]) in [
            ("Bounce 1.mp3", []), ("Bounce 2 no drums.mp3", [[.band: "Bounce 2 no drums.mp3"]])
        ] {
            #expect(
                Self.suggestions(in: folder, for: [song], hearing: [path: facts])
                    .filter { suggestion in suggestion.files.values.contains(path) }
                    .map(\.files) == files
            )
        }
    }

    @Test("[SR-9930eb/AK-dtwx] suggests the song with almost the same name")
    func suggestsByName() throws {
        var folder: TestFolder = .init()
        try folder.write("Album/02 winternight Drums.mp3", "Falen leaves.mid")

        #expect(
            Self.suggestions(in: folder, for: songs, hearing: [:]) == [
                Suggestion(song: songs[1].id, files: [.drums: "Album/02 winternight Drums.mp3"]),
                Suggestion(song: songs[0].id, files: [.score: "Falen leaves.mid"])
            ]
        )
    }

    @Test("[SR-9930eb/AK-sh63] suggests nothing if two songs fit equally well, also no third one")
    func suggestsNoRival() throws {
        var folder: TestFolder = .init()
        try folder.write("Winter Night.mp3")
        let rivals: [KnownSong] = ["Winter Night", "Winter Night", "Winter Light"].map { name in
            KnownSong(id: UUID(), names: [name], duration: Self.length, hasDrums: false)
        }

        #expect(Self.suggestions(in: folder, for: rivals, hearing: [:]).isEmpty)
        #expect(Self.suggestions(in: folder, for: rivals.suffix(1), hearing: [:]).count == 1)
    }

    @Test("[SR-9930eb/AK-sh63] suggests nothing if two files fit the same part equally well")
    func suggestsNoRivalFile() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mp3", "b.mp3")
        let facts: RecordingFacts = .init(duration: Self.length, title: nil, scores: [])

        #expect(Self.suggestions(in: folder, for: songs, hearing: ["a.mp3": facts, "b.mp3": facts]).isEmpty)
    }

    @Test("[SR-9930eb/AK-tk46] suggests nothing for a file that fits no song")
    func suggestsNoStranger() throws {
        var folder: TestFolder = .init()
        try folder.write("Idea.mid", "Other/Drums.mp3")

        #expect(Self.suggestions(in: folder, for: songs, hearing: [:]).isEmpty)
    }

    @Test("[SR-9930eb/AK-cfnf] suggests new songs of files with almost the same names")
    func suggestsNewSongs() throws {
        var folder: TestFolder = .init()
        try folder.write("Sunday.mid", "Moon.mid", "Sundy.mp3", "02 Moon.mp3", "Sundy Drums.mp3")

        #expect(
            Self.suggestions(in: folder, for: songs, hearing: [:]) == [
                Suggestion(song: nil, files: [.score: "Moon.mid", .band: "02 Moon.mp3"]),
                Suggestion(
                    song: nil,
                    files: [.score: "Sunday.mid", .band: "Sundy.mp3", .drums: "Sundy Drums.mp3"]
                )
            ]
        )
    }

    @Test("[SR-9930eb/AK-cfnf] tells the drums of a new song from the band by the strokes")
    func suggestsNewSongByStrokes() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "b.mid", "1.mp3", "2.mp3")
        let first: [FolderFile] = folder.plan.unplaced.filter { file in file.place.path == "a.mid" }

        let suggestions: [Suggestion] = Self.suggestions(
            in: folder,
            for: [],
            hearing: [
                "1.mp3": RecordingFacts(duration: Self.length, title: nil, scores: Set(first)),
                "2.mp3": RecordingFacts(duration: Self.length, title: nil, scores: [])
            ]
        )

        #expect(
            suggestions == [Suggestion(song: nil, files: [.score: "a.mid", .band: "2.mp3", .drums: "1.mp3"])]
        )
    }

    @Test(
        "[SR-9930eb/AK-bnsz] suggests no recording for the drums if only the order of the files speaks for it",
        arguments: [
            (["1.mp3": true, "2.mp3": false, "3.mp3": false], []), (["1.mp3": true, "2.mp3": true], []),
            (["1.mp3": false, "2.mp3": false], []),
            (["1.mp3": true, "2 no drums.mp3": false], ["2 no drums.mp3"])
        ]
    )
    func suggestsNoDrumsByOrder(sounding: [String: Bool], bands: [String]) throws {
        var folder: TestFolder = .init()
        try folder.write("Notes.mid")
        let scores: Set<FolderFile> = .init(folder.plan.unplaced)
        for path: String in sounding.keys {
            try folder.write(path)
        }

        let suggestions: [Suggestion] = Self.suggestions(
            in: folder,
            for: [],
            hearing: sounding.mapValues { hasStrokes in
                RecordingFacts(duration: Self.length, title: nil, scores: hasStrokes ? scores : [])
            }
        )

        #expect(suggestions.map(\.files) == bands.map { band in [.score: "Notes.mid", .band: band] })
    }

    @Test(
        "[SR-9930eb/AK-dtwx] [SR-9930eb/AK-tk46] suggests a song only for a name that is almost its title",
        arguments: [
            ("Winternacht.mp3", true), ("Winter Night Rough 2.mp3", true), ("Long Winter Day.mp3", false)
        ]
    )
    func suggestsByLikeness(path: String, isAlike: Bool) throws {
        var folder: TestFolder = .init()
        try folder.write(path)
        let winterNight: KnownSong = .init(
            id: UUID(),
            names: ["Winter Night"],
            duration: Self.length,
            hasDrums: false
        )

        #expect(Self.suggestions(in: folder, for: [winterNight], hearing: [:]).count == (isAlike ? 1 : 0))
    }
}
