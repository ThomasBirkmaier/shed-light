import Testing

@testable import SongFolder

/// Checks which files become songs because of what they hold.
@Suite("Songs from files whose names do not fit")
struct ContentTests {
    /// What the app hears in a recording.
    private struct Sound {
        /// The length in seconds.
        var duration: Double = ContentTests.length
        /// The title that the recording says about itself.
        var title: String?
        /// The paths of the MIDI files whose strokes sound in the recording.
        var scores: [String] = []
    }

    /// The length of the first song in seconds.
    private static let length: Double = 200
    /// A length that is longer by more than two exports of the same song can differ.
    private static let otherLength: Double = 200.2

    /// Finds the songs in the folder by what the app heard in each recording.
    ///
    /// - Parameters:
    ///   - folder: The folder, which has one puzzle.
    ///   - heard: What the app hears by the path of the recording.
    /// - Returns: The plan with these songs.
    /// - Throws: An error if the folder has no puzzle.
    private static func plan(
        for folder: inout TestFolder,
        hearing heard: [String: Sound]
    ) throws -> FolderPlan {
        let puzzle: PuzzlingFiles = try #require(folder.plan.puzzles.first)
        var facts: [FolderFile: RecordingFacts] = [:]
        for file: FolderFile in puzzle.recordings {
            facts[file] = heard[file.place.path].map { sound in
                RecordingFacts(
                    duration: sound.duration,
                    title: sound.title,
                    scores: Set(puzzle.scores.filter { score in sound.scores.contains(score.place.path) })
                )
            }
        }
        folder.matches = puzzle.matches(by: facts)
        return folder.plan
    }

    @Test("[SR-93c4a4/AK-sv0j] joins each MIDI file with the recording that holds its strokes")
    func joinsByStrokes() throws {
        var folder: TestFolder = .init()
        try folder.write("Live/a.mid", "Live/b.mid", "Live/Night.mp3", "Live/Day Drums.mp3")

        let plan: FolderPlan = try Self.plan(
            for: &folder,
            hearing: [
                "Live/Night.mp3": Sound(scores: ["Live/b.mid"]),
                "Live/Day Drums.mp3": Sound(scores: ["Live/a.mid"])
            ]
        )

        #expect(plan.changes.map(\.name) == ["Day", "Night"])
        #expect(plan.changes.map(\.album) == ["Live", "Live"])
        #expect(plan.puzzles.isEmpty)
        folder.sync()
        #expect(
            folder.songs == [["Live/a.mid", nil, "Live/Day Drums.mp3"], ["Live/b.mid", "Live/Night.mp3", nil]]
        )
        #expect(folder.waiting.isEmpty)
    }

    @Test("[SR-93c4a4/AK-xx4x] joins the only MIDI file with the only recording that holds its strokes")
    func joinsOnlyScore() throws {
        var folder: TestFolder = .init()
        try folder.write("Inst 1.mid", "Night.mp3", "Day.mp3")

        _ = try Self.plan(
            for: &folder,
            hearing: [
                "Day.mp3": Sound(duration: Self.otherLength), "Night.mp3": Sound(scores: ["Inst 1.mid"])
            ]
        )
        folder.sync()

        #expect(folder.songs == [["Inst 1.mid", "Night.mp3", nil]])
        #expect(folder.waiting == ["Day.mp3": .noScore])
    }

    @Test("[SR-93c4a4/AK-bxgz] gives each song the band that has the length and the title of its drums")
    func joinsBand() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "b.mid", "1.mp3", "2.mp3", "3.mp3", "4.mp3", "5.mp3")

        _ = try Self.plan(
            for: &folder,
            hearing: [
                "1.mp3": Sound(title: "Day", scores: ["a.mid"]), "2.mp3": Sound(title: "Night"),
                "3.mp3": Sound(title: "Night", scores: ["b.mid"]), "4.mp3": Sound(title: "Day"),
                "5.mp3": Sound(duration: Self.otherLength, title: "Day")
            ]
        )
        folder.sync()

        #expect(folder.songs == [["a.mid", "4.mp3", "1.mp3"], ["b.mid", "2.mp3", "3.mp3"]])
        #expect(folder.waiting == ["5.mp3": .noScore])
    }

    @Test("[SR-93c4a4/AK-htkm] tells the drums from a recording of everything by the name")
    func tellsMixApart() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "b.mid", "1.mp3", "2 Drums.mp3", "3.mp3", "4.mp3", "5 Drums.mp3")

        _ = try Self.plan(
            for: &folder,
            hearing: [
                "1.mp3": Sound(title: "Day", scores: ["a.mid"]),
                "2 Drums.mp3": Sound(title: "Day", scores: ["a.mid"]), "3.mp3": Sound(title: "Day"),
                "4.mp3": Sound(title: "Night", scores: ["b.mid"]),
                "5 Drums.mp3": Sound(title: "Night", scores: ["b.mid"])
            ]
        )
        folder.sync()

        #expect(folder.songs == [["a.mid", "3.mp3", "2 Drums.mp3"], ["b.mid", "4.mp3", "5 Drums.mp3"]])
        #expect(folder.waiting == ["1.mp3": .noScore])
    }

    @Test("[SR-93c4a4/AK-q3bj] takes no recording that holds the strokes of two MIDI files")
    func leavesTwoScores() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "b.mid", "1.mp3")

        let plan: FolderPlan = try Self.plan(
            for: &folder,
            hearing: ["1.mp3": Sound(scores: ["a.mid", "b.mid"])]
        )

        #expect(plan.changes.isEmpty)
    }

    @Test("[SR-93c4a4/AK-qbzt] takes nothing if two recordings can be the band")
    func leavesTwoBands() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "1.mp3", "2.mp3", "3.mp3")

        let plan: FolderPlan = try Self.plan(
            for: &folder,
            hearing: [
                "1.mp3": Sound(title: "Day", scores: ["a.mid"]), "2.mp3": Sound(title: "Day"),
                "3.mp3": Sound()
            ]
        )

        #expect(plan.changes.isEmpty)
    }

    @Test("[SR-93c4a4/AK-qbzt] takes nothing if two songs lay claim to the same band")
    func leavesSharedBand() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "b.mid", "1.mp3", "2.mp3", "3.mp3")

        let plan: FolderPlan = try Self.plan(
            for: &folder,
            hearing: [
                "1.mp3": Sound(scores: ["a.mid"]), "2.mp3": Sound(scores: ["b.mid"]),
                "3.mp3": Sound()
            ]
        )

        #expect(plan.changes.isEmpty)
    }

    @Test("[SR-93c4a4/AK-xzv4] fetches all files before it compares them")
    func waitsForFiles() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "b.mid", "1.mp3")
        try folder.announce("2.mp3")

        #expect(folder.plan.puzzles.isEmpty)
        #expect(folder.plan.missing.map(\.path) == ["2.mp3"])

        try folder.fetch("2.mp3")
        #expect(folder.plan.puzzles.map(\.recordings.count) == [2])
        // Without the facts about a recording, the app knows too little.
        let plan: FolderPlan = try Self.plan(for: &folder, hearing: ["1.mp3": Sound(scores: ["a.mid"])])
        #expect(plan.changes.isEmpty)
    }

    @Test("[SR-93c4a4/AK-t8wt] sees a puzzle only where the names do not fit")
    func seesNoPuzzle() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3", "Other/a.mid", "Third/1.mp3", "Third/2.mp3")

        #expect(folder.plan.puzzles.isEmpty)
    }
}
