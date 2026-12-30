import Testing

@testable import PracticeCore

/// Checks how the app counts the bars of a song and follows its tempos.
@Suite
struct BarTests {
    /// Returns the length of each practice bar in quarter notes.
    private static func quarters(of song: Song) -> [Int] {
        song.practiceBars.map { bar in bar.range.length / Position.ticksPerQuarter }
    }

    @Test("[SR-b460e3/AK-y069] starts a new bar where the time signature changes")
    func changedTimeSignature() {
        let song = Sketch(bars: [Sketch.groove, Sketch.waltz, Sketch.waltz, Sketch.groove]).song

        #expect(song.bars.map(\.number) == [1, 2, 3, 4])
        #expect(song.bars.map(\.timeSignature.beats) == [4, 3, 3, 4])
        #expect(Self.quarters(of: song) == [4, 3, 3, 4])
    }

    @Test("[SR-b460e3/AK-yng5] ends a bar early if the time signature changes within it")
    func cutBar() {
        let score = Score(
            notes: [DrumNote(position: Position(sixteenths: 40), instrument: .kick, velocity: 100)],
            tempoChanges: [],
            meterChanges: [
                MeterChange(position: Position(sixteenths: 20), timeSignature: TimeSignature(quarters: 3))
            ],
            markers: [],
            source: .unknown
        )
        let song = Song(score: score, audioDuration: nil, edits: .unchanged)

        #expect(Self.quarters(of: song) == [4, 1, 3, 3])
    }

    @Test("[SR-b460e3/AK-dtkj] ends with the bar of the last stroke or of the end of the recording")
    func end() {
        let sketch = Sketch(bars: [Sketch.groove, Sketch.groove, Sketch.rest])

        #expect(sketch.song.bars.count == 2)
        #expect(Song(score: sketch.score, audioDuration: 1, edits: .unchanged).bars.count == 2)
        #expect(Song(score: sketch.score, audioDuration: 4, edits: .unchanged).bars.count == 2)
        #expect(Song(score: sketch.score, audioDuration: 4.1, edits: .unchanged).bars.count == 3)
    }

    @Test("[SR-b460e3/AK-yp07] makes no bar for a recording that ends with the last one")
    func overhang() {
        let tempos = Array(60...220)
        let counts = tempos.map { tempo in
            var sketch = Sketch(bars: Sketch.phrase)
            sketch.tempos = [0: tempo]
            let seconds = 32 * 60 / Double(tempo)
            return Song(score: sketch.score, audioDuration: seconds, edits: .unchanged).bars.count
        }

        #expect(counts == tempos.map { _ in 8 })
    }

    @Test("[SR-ce2a87/AK-pjcv] makes a bar for a last stroke just before its start")
    func earlyLastStroke() {
        var sketch = Sketch(bars: [Sketch.groove, Sketch.groove, [.kick: "X---------------"]])
        sketch.delays = [2: -154]

        #expect(sketch.song.bars.count == 3)
    }

    @Test("[SR-b460e3/AK-dtkj] has a bar for a last stroke on a bar line between two 64th notes")
    func lastStrokeOnUnevenLine() {
        let line = Position(ticks: Position(sixteenths: 17).ticks + 1_280)
        let score = Score(
            notes: [Position.zero, line].map { place in
                DrumNote(position: place, instrument: .kick, velocity: 100)
            },
            tempoChanges: [],
            meterChanges: [MeterChange(position: line, timeSignature: TimeSignature(quarters: 3))],
            markers: [],
            source: .unknown
        )
        let song = Song(score: score, audioDuration: nil, edits: .unchanged)

        #expect(song.bars.last?.range.lowerBound == line)
        #expect(song.end > line)
    }

    @Test("[SR-c78327/AK-phm8] joins single quarter notes to bars like the one before")
    func joinedQuarters() {
        let quarters = [Sketch.Bar](repeating: Sketch.quarter, count: 6)
        let song = Sketch(bars: [Sketch.waltz] + quarters + [Sketch.waltz]).song

        #expect(song.bars.count == 8)
        #expect(Self.quarters(of: song) == [3, 3, 3, 3])
        #expect(song.practiceBars.map(\.number) == [1, 2, 5, 8])
        #expect(song.practiceBars.map(\.joinsQuarterBars) == [false, true, true, false])
    }

    @Test("[SR-c78327/AK-kj5r] makes a shorter bar of the quarter notes that are left")
    func leftQuarters() {
        let quarters = [Sketch.Bar](repeating: Sketch.quarter, count: 5)
        let song = Sketch(bars: [Sketch.groove] + quarters + [Sketch.groove]).song

        #expect(Self.quarters(of: song) == [4, 4, 1, 4])
    }

    @Test("[SR-c78327/AK-n9gx] starts a new bar where a section starts")
    func sectionWithinQuarters() {
        let quarters = [Sketch.Bar](repeating: Sketch.quarter, count: 6)
        let song = Sketch(bars: [Sketch.groove] + quarters + [Sketch.groove], markers: [3: "Chorus"]).song

        #expect(Self.quarters(of: song) == [4, 2, 4, 4])
        #expect(song.sections[1].bars == 2..<4)
    }

    @Test("[SR-c78327/AK-cdbn] takes the bar after the quarter notes if none comes before")
    func quartersAtStart() {
        let quarters = [Sketch.Bar](repeating: Sketch.quarter, count: 3)

        #expect(Self.quarters(of: Sketch(bars: quarters + [Sketch.waltz]).song) == [3, 3])
        #expect(Self.quarters(of: Sketch(bars: quarters + quarters + [Sketch.waltz]).song) == [3, 3, 3])
        #expect(Self.quarters(of: Sketch(bars: quarters).song) == [3])
    }

    @Test("[SR-0fd4ca/AK-bb2z] tells the second of a place after tempo changes")
    func seconds() {
        var sketch = Sketch(bars: [Sketch.groove, Sketch.groove, Sketch.groove])
        sketch.tempos = [0: 120, 1: 60, 2: 240]

        #expect(sketch.song.tempoMap.seconds(at: sketch.start(ofBar: 1)) == 2)
        #expect(sketch.song.tempoMap.seconds(at: sketch.start(ofBar: 2)) == 6)
        #expect(sketch.song.duration == 7)
    }

    @Test(
        "[SR-0fd4ca/AK-xfyt] tells the place of a second after tempo changes",
        arguments: [0, 1, 2, 5.5, 6, 6.75])
    func place(second: Double) {
        var sketch = Sketch(bars: [Sketch.groove, Sketch.groove, Sketch.groove])
        sketch.tempos = [0: 120, 1: 60, 2: 240]
        let map = sketch.song.tempoMap

        #expect(abs(map.seconds(at: map.position(atSeconds: second)) - second) < 0.1 / 1_000)
        #expect(map.position(atSeconds: -1) == .zero)
        #expect(map.position(atSeconds: .infinity) == .maximum)
    }

    @Test("[SR-0fd4ca/AK-xfyt] finds each tick again by its second")
    func sameTick() {
        let map = TempoMap(changes: [TempoChange(position: .zero, microsecondsPerQuarter: 473_934)])
        let places = (0..<4_000).map(Position.init(ticks:))

        #expect(places.map { place in map.position(atSeconds: map.seconds(at: place)) } == places)
    }
}
