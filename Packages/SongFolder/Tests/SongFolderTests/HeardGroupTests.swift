import Testing

/// Checks which recording of a song the app takes for what, by their sound and their names.
@Suite("Parts of a song that the app hears")
struct HeardGroupTests {
    /// The MIDI file of the song.
    private static let score: String = "Notes.mid"

    /// Lets the app listen to the recordings of one song and take it.
    ///
    /// - Parameter sounds: What the app hears by the path of the recording.
    /// - Returns: The recording of the song and that of its drums, or nothing if the app takes none.
    /// - Throws: An error that fails the test.
    private static func parts(from sounds: [String: Sound]) throws -> [String?] {
        var folder: TestFolder = .init()
        try folder.write(score)
        for path: String in sounds.keys.sorted() {
            try folder.write(path)
        }
        try folder.listen(to: sounds)
        folder.sync()
        return folder.songs.first.map { files in Array(files.dropFirst()) } ?? []
    }

    /// Returns a recording in which the strokes surely sound, together with other recordings.
    private static func strokes(with parts: String...) -> Sound { Sound(scores: [score], parts: parts) }

    /// Returns a recording without sure strokes in which other recordings sound.
    private static func music(with parts: String...) -> Sound { Sound(parts: parts) }

    /// Returns a recording in which the strokes only seem to sound.
    private static func beat() -> Sound { Sound(doubtfulScores: [score]) }

    @Test("[SR-93c4a4/AK-htkm] finds the drums although the others play on the beat")
    func findsDrumsBesideBeat() throws {
        #expect(
            try Self.parts(
                from: [
                    "1.mp3": Self.strokes(with: "2.mp3", "3.mp3"), "2.mp3": Self.strokes(),
                    "3.mp3": Self.beat()
                ]
            ) == ["3.mp3", "2.mp3"]
        )
        #expect(
            try Self.parts(from: ["1.mp3": Self.strokes(with: "2.mp3"), "2.mp3": Self.beat()]) == [
                "2.mp3", nil
            ]
        )
    }

    @Test("[SR-93c4a4/AK-htkm] finds the drums although a click sounds in all recordings")
    func findsDrumsBesideClick() throws {
        #expect(
            try Self.parts(
                from: [
                    "1.mp3": Self.strokes(with: "2.mp3", "3.mp3"), "2.mp3": Self.strokes(),
                    "3.mp3": Self.music(with: "1.mp3", "2.mp3")
                ]
            ) == ["3.mp3", "2.mp3"]
        )
    }

    @Test("[SR-93c4a4/AK-tm1f] goes by two names that say the parts, also with a click in both")
    func findsPartsWithClick() throws {
        let (band, drums): (String, String) = ("Night no drums.mp3", "Night Drums.mp3")
        for sound: Sound in [Self.music(), Self.music(with: drums), Self.beat()] {
            #expect(try Self.parts(from: [drums: Self.strokes(with: band), band: sound]) == [band, drums])
        }
    }

    @Test("[SR-93c4a4/AK-mx7d] takes no recording of everything for the drums, also if the others play loud")
    func leavesMixBesideLoudBand() throws {
        for mix: String in ["1.mp3", "2 Drums.mp3"] {
            #expect(
                try Self.parts(from: [mix: Self.strokes(with: "3.mp3"), "3.mp3": Self.music(with: mix)])
                    == ["3.mp3", nil]
            )
        }
    }

    @Test("[SR-93c4a4/AK-y95c] goes by the names if the recordings share no sound")
    func goesByNames() throws {
        for parts: [String] in [[], ["Song.mp3"]] {
            let drums: Sound = .init(scores: [Self.score], parts: parts)
            let mix: Sound = .init(scores: [Self.score], parts: parts.isEmpty ? [] : ["Song Drums.mp3"])
            #expect(
                try Self.parts(from: ["Song.mp3": mix, "Song Drums.mp3": drums]) == [
                    "Song.mp3", "Song Drums.mp3"
                ]
            )
            #expect(
                try Self.parts(from: ["Song.mp3": mix, "Song Drums.mp3": drums, "Take.mp3": Self.music()])
                    == ["Take.mp3", "Song Drums.mp3"]
            )
        }
    }

    @Test("[SR-93c4a4/AK-vmj2] believes a name that says that the drums are missing")
    func believesName() throws {
        #expect(
            try Self.parts(from: [
                "1.mp3": Self.strokes(with: "2 no drums.mp3"), "2 no drums.mp3": Self.strokes()
            ])
                == ["2 no drums.mp3", nil]
        )
        #expect(
            try Self.parts(
                from: [
                    "1.mp3": Self.strokes(with: "2 no drums.mp3", "3.mp3"), "2 no drums.mp3": Self.strokes(),
                    "3.mp3": Self.strokes()
                ]
            ) == ["2 no drums.mp3", "3.mp3"]
        )
    }

    @Test(
        "[SR-93c4a4/AK-ssks] takes no recording of the same length that has nothing in common with the song")
    func leavesStranger() throws {
        for (part, stranger): (Sound, String) in [
            (Self.strokes(), "Night.mp3"), (Self.music(), "Night Drums.mp3")
        ] {
            #expect(
                try Self.parts(
                    from: ["Day.mp3": Self.strokes(with: "Kit.mp3"), "Kit.mp3": part, stranger: Self.music()]
                ).isEmpty
            )
        }
    }

    @Test("[SR-93c4a4/AK-w3bw] takes nothing if neither the sound nor the names tell the recordings apart")
    func leavesOpenParts() throws {
        for sounds: [String: Sound] in [
            // The strokes sound in both, and nothing says which one holds the other.
            ["1.mp3": Self.strokes(with: "2.mp3"), "2.mp3": Self.strokes(with: "1.mp3")],
            ["1.mp3": Self.strokes(), "2 no drums.mp3": Self.strokes()],
            // The names say the opposite of the sound.
            ["1 no drums.mp3": Self.strokes(), "2.mp3": Self.music()],
            ["1.mp3": Self.strokes(with: "2 Drums.mp3"), "2 Drums.mp3": Self.music()],
            ["1.mp3": Self.strokes(), "2 Drums.mp3": Self.music()],
            [
                "1.mp3": Self.strokes(with: "2.mp3", "3 Drums.mp3"), "2.mp3": Self.music(),
                "3 Drums.mp3": Self.music()
            ],
            // Two recordings beside the drums can hold everything.
            ["1.mp3": Self.strokes(), "2.mp3": Self.strokes(), "3 Drums.mp3": Self.strokes()],
            // Two recordings can be the drums.
            ["1.mp3": Self.strokes(with: "2.mp3", "3.mp3"), "2.mp3": Self.strokes(), "3.mp3": Self.strokes()],
            [
                "1.mp3": Self.strokes(with: "3.mp3"), "2.mp3": Self.strokes(with: "3.mp3"),
                "3.mp3": Self.music()
            ]
        ] {
            #expect(try Self.parts(from: sounds).isEmpty, "\(sounds.keys.sorted())")
        }
    }
}
