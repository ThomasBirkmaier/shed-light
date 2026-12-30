import Testing

import class Foundation.JSONDecoder
import class Foundation.JSONEncoder
import struct Foundation.UUID

@testable import SongFolder

/// Checks which files become songs because of what they hold.
@Suite("Songs from files whose names do not fit")
struct ContentTests {
    /// A length that is longer by more than two exports of the same song can differ.
    private static let otherLength: Double = 200.2

    @Test("[SR-93c4a4/AK-sv0j] joins each MIDI file with the recording that holds its strokes")
    func joinsByStrokes() throws {
        var folder: TestFolder = .init()
        try folder.write("Live/a.mid", "Live/b.mid", "Live/Night.mp3", "Live/Day Drums.mp3")

        let plan: FolderPlan = try folder.listen(
            to: [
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

        try folder.listen(
            to: [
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

        try folder.listen(
            to: [
                "1.mp3": Sound(title: "Day", scores: ["a.mid"]), "2.mp3": Sound(title: "Night"),
                "3.mp3": Sound(title: "Night", scores: ["b.mid"]), "4.mp3": Sound(title: "Day"),
                "5.mp3": Sound(duration: Self.otherLength, title: "Day")
            ]
        )
        folder.sync()

        #expect(folder.songs == [["a.mid", "4.mp3", "1.mp3"], ["b.mid", "2.mp3", "3.mp3"]])
        #expect(folder.waiting == ["5.mp3": .noScore])
    }

    @Test("[SR-93c4a4/AK-htkm] tells the drums from a recording of everything by the sound")
    func tellsMixApart() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "b.mid", "1.mp3", "2.mp3", "3.mp3", "4.mp3", "5.mp3", "6.mp3")

        try folder.listen(
            to: [
                "1.mp3": Sound(title: "Day", scores: ["a.mid"], parts: ["2.mp3", "3.mp3"]),
                "2.mp3": Sound(title: "Day", scores: ["a.mid"]), "3.mp3": Sound(title: "Day"),
                "4.mp3": Sound(title: "Night", scores: ["b.mid"], parts: ["5.mp3"]),
                "5.mp3": Sound(title: "Night", scores: ["b.mid"]),
                "6.mp3": Sound(duration: Self.otherLength, title: "Night")
            ]
        )
        folder.sync()

        #expect(folder.songs == [["a.mid", "3.mp3", "2.mp3"], ["b.mid", "4.mp3", "5.mp3"]])
        #expect(folder.waiting == ["1.mp3": .surplus, "6.mp3": .noScore])
    }

    @Test("[SR-93c4a4/AK-mx7d] takes no recording of everything for the drums")
    func leavesMixAside() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "1.mp3", "2 Drums.mp3")
        let sounds: [String: Sound] = [
            "1.mp3": Sound(), "2 Drums.mp3": Sound(scores: ["a.mid"], parts: ["1.mp3"])
        ]

        try folder.listen(to: sounds)
        folder.sync()
        #expect(folder.songs == [["a.mid", "1.mp3", nil]])
        #expect(folder.waiting == ["2 Drums.mp3": .surplus])

        // The next export of all files changes nothing about that, also after a start of the app.
        folder.memory = try JSONDecoder().decode(FolderMemory.self, from: JSONEncoder().encode(folder.memory))
        try folder.write("a.mid", "1.mp3", "2 Drums.mp3")
        folder.sync()
        #expect(folder.songs == [["a.mid", "1.mp3", nil]])
        #expect(folder.waiting == ["2 Drums.mp3": .surplus])

        // Neither does another format or another folder.
        try folder.write("a.mid", "1.wav", "2 Drums.wav")
        folder.sync()
        #expect(folder.songs == [["a.mid", "1.wav", nil]])
        #expect(folder.plan.unplaced.isEmpty)
        for name: String in ["a.mid", "1.mp3", "2 Drums.mp3", "1.wav", "2 Drums.wav"] {
            try folder.move(name, to: "Album/\(name)")
        }
        _ = folder.follow()
        #expect(folder.sync() == 0)
        #expect(folder.waiting["Album/2 Drums.wav"] == .surplus)

        // The drummer can still decide otherwise.
        let song: UUID = try #require(folder.library.keys.first)
        let drums: FolderFile = try folder.file("Album/2 Drums.wav")
        #expect(folder.plan.choosable.contains(drums))
        folder.decide(SongChange([.drums: drums], for: song))
        folder.sync()
        #expect(folder.songs == [["a.mid", "1.wav", "Album/2 Drums.wav"]])
    }

    @Test("[SR-93c4a4/AK-q3bj] takes no recording that holds the strokes of two MIDI files")
    func leavesTwoScores() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "b.mid", "1.mp3")

        let plan: FolderPlan = try folder.listen(
            to: ["1.mp3": Sound(scores: ["a.mid", "b.mid"])]
        )

        #expect(plan.changes.isEmpty)
    }

    @Test("[SR-93c4a4/AK-qbzt] takes nothing if two recordings can be the band")
    func leavesTwoBands() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "1.mp3", "2.mp3", "3.mp3")

        let plan: FolderPlan = try folder.listen(
            to: [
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

        let plan: FolderPlan = try folder.listen(
            to: [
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
        // A file whose name says its song does not keep the app waiting.
        try folder.write("Song.mid", "Song.mp3")
        try folder.announce("Song Drums.mp3")
        #expect(folder.plan.puzzles.map(\.recordings.count) == [2])
        // Without the facts about a recording, the app knows too little.
        let plan: FolderPlan = try folder.listen(to: ["1.mp3": Sound(scores: ["a.mid"])])
        #expect(plan.changes.isEmpty)
    }

    @Test("[SR-93c4a4] sees a puzzle only where the names do not fit")
    func seesNoPuzzle() throws {
        var folder: TestFolder = .init()
        try folder.write("Song.mid", "Song.mp3", "Other/a.mid", "Third/1.mp3", "Third/2.mp3")

        #expect(folder.plan.puzzles.isEmpty)
    }

    @Test("[SR-93c4a4/AK-k1nd] takes no recording for what the app heard in its last version")
    func forgetsOldVersion() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "b.mid", "1.mp3", "2.mp3")
        try folder.listen(to: ["1.mp3": Sound(scores: ["a.mid"]), "2.mp3": Sound(scores: ["b.mid"])])
        try folder.write("1.mp3")

        #expect(folder.sync() == 1)
        #expect(folder.songs == [["b.mid", "2.mp3", nil]])
    }

    @Test("[SR-93c4a4/AK-htkm] says at once that the recording of everything is left aside")
    func tellsSpare() throws {
        var folder: TestFolder = .init()
        try folder.write("a.mid", "1.mp3", "2.mp3", "3.mp3")

        let plan: FolderPlan = try folder.listen(
            to: [
                "1.mp3": Sound(scores: ["a.mid"], parts: ["2.mp3", "3.mp3"]),
                "2.mp3": Sound(scores: ["a.mid"]), "3.mp3": Sound()
            ]
        )

        #expect(plan.waiting.map(\.place.path) == ["1.mp3"])
        #expect(plan.waiting.map(\.reason) == [.surplus])
    }
}
