import Testing

@testable import PracticeCore

/// Checks how markers and grooves divide a song.
@Suite
struct SectionTests {
    @Test("[SR-8f63ed/AK-n2w6] starts a section at each marker")
    func markers() {
        let song = Sketch.threeSections.song

        #expect(song.sections.map(\.bars) == [0..<8, 8..<16, 16..<24])
        #expect(song.sections.map(\.index) == [0, 1, 2])
        #expect(song.sections.last?.range.upperBound == song.end)
    }

    @Test("[SR-8f63ed/AK-ysvf] makes one section of a song without markers")
    func noMarkers() {
        let song = Sketch(bars: Sketch.phrase).song

        #expect(song.sections.map(\.bars) == [0..<8])
        #expect(song.sections.map(\.name) == [nil])
    }

    @Test("[SR-8f63ed/AK-dhq2] makes a section of the bars before the first marker")
    func lateMarker() {
        let song = Sketch(bars: Sketch.phrase, markers: [2: "Verse"]).song

        #expect(song.sections.map(\.bars) == [0..<2, 2..<8])
        #expect(song.sections.map(\.name) == [nil, "Verse"])
    }

    @Test("[SR-8f63ed/AK-zz4r] moves a marker to the nearest bar line", arguments: [-7, 0, 7])
    func nearMarker(sixteenths: Int) {
        let sketch = Sketch(bars: Sketch.phrase)
        let place = sketch.start(ofBar: 4).advanced(by: sixteenths * Position.ticksPerSixteenth)
        let score = Score(
            notes: sketch.score.notes,
            tempoChanges: [],
            meterChanges: [],
            markers: [Marker(position: place, name: "Chorus")],
            source: .unknown
        )

        #expect(
            Song(score: score, audioDuration: nil, edits: .unchanged).sections.map(\.bars) == [0..<4, 4..<8])
    }

    @Test("[SR-f0ccb0/AK-b0xn] counts the sections with the same name")
    func occurrences() {
        let song = Sketch.threeSections.song

        #expect(song.sections.map(\.name) == ["Verse", "Chorus", "Verse"])
        #expect(song.sections.map(\.occurrence) == [1, 1, 2])
    }

    @Test("[SR-f0ccb0/AK-dpkg] joins the names of the markers at one bar line")
    func joinedNames() {
        let sketch = Sketch(bars: Sketch.phrase)
        let markers = ["Verse", "", "Quiet", "Verse"].map { name in Marker(position: .zero, name: name) }
        let score = Score(
            notes: sketch.score.notes,
            tempoChanges: [],
            meterChanges: [],
            markers: markers,
            source: .unknown
        )

        #expect(
            Song(score: score, audioDuration: nil, edits: .unchanged).sections.map(\.name) == [
                "Verse / Quiet"
            ]
        )
    }

    @Test("[SR-eb9015/AK-t6j8] gives sections with the same beat the same letter")
    func sameGroove() {
        let song = Sketch.threeSections.song

        #expect(song.sections.map(\.groove?.letter) == ["A", "B", "A"])
    }

    @Test("[SR-eb9015/AK-cj52] ignores the cymbals when it compares beats")
    func otherCymbals() {
        let onRide: Sketch.Bar = [
            .ride: "x-x-x-x-x-x-x-x-",
            .crashLeft: "X---------------",
            .snare: "----X-------X---",
            .kick: "X-------X-------"
        ]
        let ridePhrase = [Sketch.Bar](repeating: onRide, count: 8)
        let song = Sketch(bars: Sketch.plainPhrase + ridePhrase, markers: [0: "Verse", 8: "Chorus"]).song

        #expect(song.sections.map(\.groove?.letter) == ["A", "A"])
    }

    @Test("[SR-eb9015/AK-fvb2] gives sections that share exactly 75 percent of their strokes two letters")
    func exactLimit() {
        func bar(_ kick: String) -> Sketch.Bar { Sketch.groove.merging([.kick: kick]) { _, new in new } }
        let verse = [Sketch.Bar](repeating: bar("X-X---X-X-X---X-"), count: 4)
        let chorus = ["X-X---X-X-X-----", "X-X---X-X-----X-", "X-X---X---X---X-", "X---------X---X-"].map(bar)
        let song = Sketch(bars: verse + chorus, markers: [0: "Verse", 4: "Chorus"]).song

        #expect(song.sections.map(\.groove?.letter) == ["A", "B"])
    }

    @Test("[SR-eb9015/AK-ydmq] compares the toms of sections without kick and snare")
    func tomsOnly() {
        let hiHat = [Sketch.Bar](repeating: [.hiHatClosed: "x-x-x-x-x-x-x-x-"], count: 4)
        let toms = [Sketch.Bar](repeating: [.floorTom: "XXXXXXXXXXXXXXXX"], count: 4)
        let song = Sketch(bars: hiHat + toms, markers: [0: "Intro", 4: "Bridge"]).song

        #expect(song.sections.map(\.groove?.letter) == ["A", "B"])
    }

    @Test("[SR-ce2a87/AK-x1d9] gives sections the same letter if one is played a little later")
    func looseSections() {
        var sketch = Sketch(bars: Sketch.plainPhrase + Sketch.plainPhrase, markers: [0: "Verse", 8: "Chorus"])
        sketch.delays = Dictionary(uniqueKeysWithValues: (0..<16).map { bar in (bar, bar < 8 ? 430 : 522) })

        #expect(sketch.song.sections.map(\.groove?.letter) == ["A", "A"])
    }

    @Test("[SR-eb9015/AK-gxzp] gives a section without strokes no letter")
    func silentSection() {
        let rests = [Sketch.Bar](repeating: Sketch.rest, count: 4)
        let song = Sketch(bars: rests + Sketch.plainPhrase, markers: [0: "Intro", 4: "Verse"]).song

        #expect(song.sections.map(\.groove?.letter) == [nil, "A"])
    }

    @Test("[SR-eb9015/AK-rbs5] starts again with A after Z", arguments: [(0, "A"), (25, "Z"), (26, "A")])
    func letters(index: Int, letter: Character) {
        #expect(Groove(index: index).letter == letter)
    }

    @Test("[SR-8f63ed/AK-ytyt] makes no section of a marker behind the end")
    func markerBehindEnd() {
        let sketch = Sketch(bars: Sketch.phrase)
        let place = sketch.start(ofBar: 8).advanced(by: TimeSignature.standard.ticksPerBar * 4)
        let score = Score(
            notes: sketch.score.notes,
            tempoChanges: [],
            meterChanges: [],
            markers: [Marker(position: place, name: "End")],
            source: .unknown
        )
        let sections = Song(score: score, audioDuration: nil, edits: .unchanged).sections

        #expect(sections.map(\.bars) == [0..<8])
        #expect(sections.map(\.name) == [nil])
    }

    @Test("[SR-eb9015/AK-vd7f] gives sections that share more than 75 percent of their strokes one letter")
    func similarBeats() {
        // The kicks share 9 of 11 strokes.
        let bars = ["X-X---X-X-X---X-", "X-X---X-X-X-----"].flatMap { kick in
            [Sketch.Bar](repeating: [.kick: kick, .snare: "----X-------X---"], count: 4)
        }
        let song = Sketch(bars: bars, markers: [0: "Verse", 4: "Chorus"]).song

        #expect(song.sections.map(\.groove?.letter) == ["A", "A"])
    }
}
