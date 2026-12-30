import Testing

@testable import PracticeCore

/// Checks what the click counts and where it announces the next section.
@Suite
struct ClickGridTests {
    /// Eight bars, four single quarter notes and eight bars of another section.
    private static let sketch = Sketch(
        bars: Sketch.plainPhrase + [Sketch.Bar](repeating: Sketch.quarter, count: 4) + Sketch.plainPhrase,
        markers: [0: "Verse", 12: "Chorus"]
    )

    /// Returns the bars before which the time signature changes, and the beats from there on.
    private static func meters(_ announcement: SectionAnnouncement) -> [[Int]] {
        let song = sketch.song
        return song.clickGrid(announcing: announcement).meterChanges
            .map { change in
                [change.position.ticks / Position.ticksPerQuarter, change.timeSignature.beats]
            }
    }

    @Test("[SR-99dc90/AK-w78n] follows the bars of the file until the drummer wants something else")
    func asWritten() {
        #expect(PracticeSettings.standard.announcement == .asWritten)
        #expect(Self.meters(.asWritten) == [[0, 4], [32, 1], [36, 4]])
        #expect(Self.sketch.song.clickGrid(announcing: .asWritten).announcements.isEmpty)
    }

    @Test("[SR-99dc90/AK-wqxx] marks the last bars before each new section", arguments: [1, 2, 7])
    func lastBars(count: Int) {
        let sections = Sketch.threeSections
        let grid = sections.song.clickGrid(announcing: .lastBars(count))

        #expect(grid.meterChanges.count == 1)
        #expect(
            grid.announcements == [
                sections.start(ofBar: 8 - count)..<sections.start(ofBar: 8),
                sections.start(ofBar: 16 - count)..<sections.start(ofBar: 16)
            ]
        )
    }

    @Test("[SR-99dc90/AK-kfnm] never marks the first bar of a section")
    func firstBar() {
        let long = Sketch.threeSections
        let short = Sketch(bars: Sketch.phrase, markers: [0: "Intro", 1: "Verse"])
        let mixed = Sketch(bars: Sketch.phrase, markers: [0: "Intro", 1: "Verse", 3: "Chorus"])

        #expect(
            long.song.clickGrid(announcing: .lastBars(20)).announcements == [
                long.start(ofBar: 1)..<long.start(ofBar: 8),
                long.start(ofBar: 9)..<long.start(ofBar: 16)
            ]
        )
        #expect(short.song.clickGrid(announcing: .lastBars(1)).announcements.isEmpty)
        #expect(
            mixed.song.clickGrid(announcing: .lastBars(2)).announcements == [
                mixed.start(ofBar: 2)..<mixed.start(ofBar: 3)
            ]
        )
    }

    @Test("[SR-99dc90/AK-r7cg] counts single quarter notes as ordinary bars")
    func silent() {
        #expect(Self.meters(.silent) == [[0, 4]])
        #expect(Self.sketch.song.clickGrid(announcing: .silent).announcements.isEmpty)
        #expect(Self.meters(.lastBars(1)) == [[0, 4]])
    }

    @Test("[SR-99dc90/AK-bmpj] starts a bar where a time signature cuts the one before short")
    func cutBar() {
        let cut = Position(ticks: Position.ticksPerQuarter * 6)
        let score = Score(
            notes: Sketch(bars: Sketch.plainPhrase).score.notes,
            tempoChanges: [],
            meterChanges: [.zero, cut].map { place in
                MeterChange(position: place, timeSignature: TimeSignature(quarters: 4))
            },
            markers: [],
            source: .unknown
        )
        let song = Song(score: score, audioDuration: nil, edits: .unchanged)
        for announcement in [SectionAnnouncement.asWritten, .silent] {
            #expect(song.clickGrid(announcing: announcement).meterChanges.map(\.position) == [.zero, cut])
        }
    }
}
