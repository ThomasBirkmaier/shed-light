import Testing

@testable import PracticeCore

/// Checks which places of a song the app takes for fills.
@Suite
struct FillTests {
    /// Returns the bar and beat of the start and the length in quarter notes of each fill.
    private static func fills(of bars: [Sketch.Bar]) -> [[Int]] {
        Sketch(bars: bars).song.spots.map { spot in
            [spot.barIndex, spot.beat, spot.range.length / Position.ticksPerQuarter]
        }
    }

    /// Returns eight bars of the beat with the given bar at the end.
    private static func phrase(endingWith bar: Sketch.Bar) -> [Sketch.Bar] {
        Sketch.phrase.dropLast() + [bar]
    }

    @Test("[SR-993de2/AK-pnq6] finds a fill on the toms and one on the snare")
    func tomsAndSnare() {
        #expect(Self.fills(of: Sketch.phrase) == [[7, 3, 2]])
        #expect(Self.fills(of: Self.phrase(endingWith: Sketch.otherFill)) == [[7, 3, 2]])
    }

    @Test("[SR-993de2/AK-c148] finds a fill over a running kick")
    func runningKick() {
        let carpet = "XXXXXXXXXXXXXXXX"
        let beat = Sketch.groove.merging([.kick: carpet]) { _, new in new }
        let fill = Sketch.fill.merging([.kick: carpet]) { _, new in new }
        let bars = [Sketch.Bar](repeating: beat, count: 7) + [fill]

        #expect(Self.fills(of: bars) == [[7, 3, 2]])
    }

    @Test("[SR-993de2/AK-zvgh] takes no ghost notes for a fill")
    func ghostNotes() {
        let ghosts: Sketch.Bar = [
            .hiHatClosed: "x-x-x-x-x-x-x-x-",
            .snare: "----X--g-gg-Xggg",
            .kick: "X-------X-------"
        ]

        #expect(Self.fills(of: Self.phrase(endingWith: ghosts)).isEmpty)
    }

    @Test("[SR-993de2/AK-ch4z] takes no beat for a fill that goes on")
    func steadyBeats() {
        let onToms: Sketch.Bar = [.floorTom: "XXXXXXXXXXXXXXXX", .kick: "X-------X-------"]

        #expect(Self.fills(of: Sketch.plainPhrase).isEmpty)
        #expect(Self.fills(of: [Sketch.Bar](repeating: onToms, count: 8)).isEmpty)
    }

    @Test("[SR-993de2/AK-p99n] takes a single stroke more for no fill")
    func singleStroke() {
        let accent = Sketch.groove.merging([.tom1: "--------------X-"]) { _, new in new }

        #expect(Self.fills(of: Self.phrase(endingWith: accent)).isEmpty)
    }

    @Test("[SR-993de2/AK-sykt] lets a fill last to the end of the bar if the beat does not come back")
    func restAfterFill() {
        let stop: Sketch.Bar = [
            .hiHatClosed: "x-x-x-x---------",
            .snare: "----X-----------",
            .kick: "X---------------",
            .tom1: "--------XXXX----"
        ]
        let early: Sketch.Bar = [
            .hiHatClosed: "x-x-----x-x-x-x-",
            .snare: "------------X---",
            .kick: "X-------X-------",
            .tom1: "----XXXX--------"
        ]

        #expect(Self.fills(of: Self.phrase(endingWith: stop)) == [[7, 3, 2]])
        #expect(Self.fills(of: Self.phrase(endingWith: early)) == [[7, 2, 1]])
    }

    @Test("[SR-993de2/AK-qq71] makes one fill of strokes that go on over the bar line")
    func twoBars() {
        let whole: Sketch.Bar = [.tom1: "XXXXXXXX--------", .floorTom: "--------XXXXXXXX"]
        let bars = Sketch.plainPhrase + Sketch.phrase + [whole] + Sketch.plainPhrase

        #expect(Self.fills(of: bars) == [[15, 3, 6]])
    }

    @Test("[SR-993de2/AK-hcrb] finds a fill on the beats that only a longer bar has")
    func longerBar() {
        let five: Sketch.Bar = [
            .hiHatClosed: "x-x-x-x-------------",
            .snare: "----X---XXXX--------",
            .kick: "X-------------------",
            .tom1: "------------XXXX----",
            .floorTom: "----------------XXXX"
        ]
        let six: Sketch.Bar = [
            .hiHatClosed: "x-x-x-x-x-x-x-x---------",
            .snare: "----X-------X---XXXX----",
            .kick: "X-------X---------------",
            .floorTom: "--------------------XXXX"
        ]
        let plain: Sketch.Bar = [
            .hiHatClosed: "x-x-x-x-x-x-x-x-x-x-x-x-",
            .snare: "----X-------X-------X---",
            .kick: "X-------X-------X-------"
        ]

        #expect(Self.fills(of: Self.phrase(endingWith: five)) == [[7, 3, 3]])
        #expect(Self.fills(of: Self.phrase(endingWith: six)) == [[7, 5, 2]])
        #expect(Self.fills(of: Self.phrase(endingWith: plain)).isEmpty)
    }

    @Test("[SR-993de2/AK-ckjf] makes one fill of a bar that is busy at its start and its end")
    func busyEnds() {
        let bar: Sketch.Bar = [
            .tom1: "XXXX----X-------",
            .floorTom: "------------XXXX",
            .kick: "------X---X-----"
        ]

        #expect(Self.fills(of: Self.phrase(endingWith: bar)) == [[7, 1, 4]])
    }

    @Test("[SR-993de2/AK-nmtf] finds a fill on the snare after a beat on the toms")
    func afterToms() {
        let beat: Sketch.Bar = [.floorTom: "X-XXX-XXX-XXX-XX", .kick: "X-------X-------"]
        let fill: Sketch.Bar = [
            .floorTom: "X-XXX-XX--------",
            .snare: "--------XXXXXXXX",
            .kick: "X---------------"
        ]

        #expect(Self.fills(of: [Sketch.Bar](repeating: beat, count: 7) + [fill]) == [[7, 3, 2]])
    }

    @Test("[SR-993de2/AK-xqhb] finds the fill of a part with another beat, not the part itself")
    func otherPart() {
        let beat: Sketch.Bar = [.floorTom: "x-x-XxxXx-x-Xxxx", .kick: "X-------X-------"]
        let fill: Sketch.Bar = [
            .floorTom: "x-x-Xxx---------",
            .snare: "--------XXXXXXXX",
            .kick: "X---------------"
        ]
        let around = Sketch.plainPhrase + Sketch.plainPhrase

        #expect(
            Self.fills(of: around + [Sketch.Bar](repeating: beat, count: 7) + [fill] + around) == [[23, 3, 2]]
        )
    }

    @Test("[SR-993de2/AK-y230] finds the same fill behind silent bars", arguments: [1, 2, 8, 20])
    func silenceBefore(bars: Int) {
        let beat: Sketch.Bar = [.floorTom: "X-XXX-XXX-XXX-XX", .kick: "X-------X-------"]
        let fill: Sketch.Bar = [
            .floorTom: "X-XXX-XX--------", .snare: "--------XXXXXXXX", .kick: "X---------------"
        ]
        let song = [Sketch.Bar](repeating: beat, count: 7) + [fill]

        #expect(Self.fills(of: song) == [[7, 3, 2]])
        #expect(
            Self.fills(of: [Sketch.Bar](repeating: Sketch.rest, count: bars) + song) == [[bars + 7, 3, 2]]
        )
    }

    @Test("[SR-993de2/AK-c261] finds a fill of two bars in a section of three")
    func shortSection() {
        let fill: [Sketch.Bar] = [
            [.tom1: "XXXXXXXX--------", .tom2: "--------XXXXXXXX"],
            [.tom2: "XXXXXXXX--------", .floorTom: "--------XXXXXXXX"]
        ]
        let song = Sketch(
            bars: Sketch.plainPhrase + [Sketch.groove] + fill + Sketch.plainPhrase,
            markers: [0: "Verse", 8: "Break", 11: "Chorus"]
        )
        .song

        #expect(song.spots.map(\.barIndex) == [9])
        #expect(song.spots.map(\.range.length) == [8 * Position.ticksPerQuarter])
        #expect(song.spots.map(\.sectionIndex) == [1])
        #expect(song.spots.map(\.leadsToNextSection) == [true])
    }

    @Test("[SR-993de2/AK-p7w4] finds a fill in a section that has too few bars to compare", arguments: [1, 2])
    func shortestSections(count: Int) {
        let song = Sketch(
            bars: Sketch.plainPhrase + Sketch.phrase.suffix(count) + Sketch.plainPhrase,
            markers: [0: "Verse", 8: "Break", 8 + count: "Chorus"]
        )
        .song

        #expect(song.spots.map(\.barIndex) == [7 + count])
        #expect(song.spots.map(\.beat) == [3])
        #expect(song.spots.map(\.range.upperBound) == [song.sections[1].range.upperBound])
    }

    @Test("[SR-993de2/AK-jx4g] finds the beat of a fill in a bar of six eighth notes")
    func compoundTime() {
        let beat: Sketch.Bar = [.hiHatClosed: "x-x-x-x-x-x-", .kick: "X-----------", .snare: "------X-----"]
        let fill: Sketch.Bar = [
            .hiHatClosed: "x-x-x-------",
            .kick: "X-----------",
            .tom1: "------XXX---",
            .floorTom: "---------XXX"
        ]
        let score = Sketch(bars: [Sketch.Bar](repeating: beat, count: 7) + [fill]).score
        let meters = [TimeSignature(beats: 6, noteValue: 8)].compactMap(\.self)
            .map { signature in MeterChange(position: .zero, timeSignature: signature) }
        let compound = Score(
            notes: score.notes,
            tempoChanges: score.tempoMap.changes,
            meterChanges: meters,
            markers: [],
            source: .unknown
        )
        let spot = Song(score: compound, audioDuration: nil, edits: .unchanged).spots.first

        #expect(spot?.barIndex == 7)
        #expect(spot?.beat == 4)
        #expect(spot?.range.length == 6 * Position.ticksPerSixteenth)
    }

    @Test("[SR-ce2a87/AK-hw2w] recognises a fill that is played a little later")
    func looseFills() {
        var sketch = Sketch(bars: Sketch.phrase + Sketch.phrase)
        sketch.delays = Dictionary(uniqueKeysWithValues: (0..<16).map { bar in (bar, bar < 8 ? 430 : 522) })
        let spots = sketch.song.spots

        #expect(spots.map(\.range) == Sketch(bars: sketch.bars).song.spots.map(\.range))
        #expect(spots.last?.twin == spots.first?.id)
        #expect(spots.count == 2)
    }

    @Test("[SR-92b7ff/AK-qctr] names the first fill if a later one resembles only the one between them")
    func twinChain() {
        let kicks = ["X---X---X-------", "X---X---X---X---", "X---X---X---XXX-"]
        let bars = kicks.flatMap { kick in
            Self.phrase(endingWith: [
                .snare: "XXXXXXXX--------", .floorTom: "--------XXXXXXXX", .kick: kick
            ])
        }
        let spots = Sketch(bars: bars).song.spots

        #expect(spots.map(\.twin) == [nil, spots[0].id, spots[0].id])
    }

    @Test("[SR-92b7ff/AK-wjw0] names the first fill with the same strokes")
    func twins() {
        let song = Sketch(bars: Sketch.phrase + Self.phrase(endingWith: Sketch.otherFill) + Sketch.phrase)
            .song

        #expect(song.spots.map(\.number) == [1, 2, 3])
        #expect(song.spots.map(\.twin) == [nil, nil, song.spots[0].id])
    }

    @Test("[SR-92b7ff/AK-hsjm] tells two fills apart that share three quarters of their strokes")
    func similarFill() {
        let toms = ["--------XXXXXXXX", "--------XXXX----"]
        let bars = toms.flatMap { line in
            Self.phrase(endingWith: [.snare: "XXXXXXXX--------", .floorTom: line])
        }

        #expect(Sketch(bars: bars).song.spots.map(\.twin) == [nil, nil])
    }
}
