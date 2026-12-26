import Testing

@testable import PracticeCore

/// Checks which places of a song the app proposes for practice.
@Suite
struct FillTests {
    /// Returns the bar and beat of the start and the length in quarter notes of each fill.
    private static func fills(of bars: [Sketch.Bar]) -> [[Int]] {
        Sketch(bars: bars).song.spots.filter { spot in spot.kind == .fill }
            .map { spot in [spot.barIndex, spot.beat, spot.range.length / Position.ticksPerQuarter] }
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

    @Test("[SR-92b7ff/AK-wjw0] names the first fill with the same strokes")
    func twins() {
        let song = Sketch(bars: Sketch.phrase + Self.phrase(endingWith: Sketch.otherFill) + Sketch.phrase)
            .song

        #expect(song.spots.map(\.number) == [1, 2, 3])
        #expect(song.spots.map(\.twin) == [nil, nil, song.spots[0].id])
    }

    @Test("[SR-3e6175/AK-gz2n] proposes a change of section that no fill leads into")
    func transitions() {
        let sketch = Sketch(
            bars: Sketch.phrase + Sketch.plainPhrase + Sketch.plainPhrase,
            markers: [0: "Verse", 8: "Chorus", 16: "Verse"]
        )
        let spots = sketch.song.spots

        #expect(spots.map(\.kind) == [.fill, .transition])
        #expect(spots.map(\.leadsToNextSection) == [true, true])
        #expect(spots.map(\.sectionIndex) == [0, 1])
        #expect(spots.last?.range == sketch.start(ofBar: 16)..<sketch.start(ofBar: 16))
    }
}
