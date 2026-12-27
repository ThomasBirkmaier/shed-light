import Testing

@testable import PracticeCore

/// Checks what happens to the changes of the drummer when a new MIDI file takes the place of the old one.
@Suite
struct NewFileTests {
    /// The difference in seconds between two places that the drummer takes for the same.
    private static let audibleError: Double = 0.07

    private static let sketch: Sketch = .threeSections

    private static let sure: AudioAlignment = .init(offset: 6, isFound: true, isReliable: true)

    private static let likely: AudioAlignment = .init(offset: 6, isFound: true, isReliable: false)

    /// Returns the song without its first fill and with a section that starts four bars after the first marker.
    private static func changed(_ song: Song) -> PracticeSession {
        let verse = song.score.markers[0].position
        return PracticeSession.placed(song).after(
            .addSectionStart(verse.advanced(by: sketch.start(ofBar: 4).ticks), name: "Quiet"),
            .removeSpot(song.spots[0].id)
        )
    }

    /// Returns the song after a new MIDI file took the place of the old one.
    private static func replaced(_ session: PracticeSession, with song: Song) -> Song {
        var record = session.record
        record.follow(song, after: session.song)
        return PracticeSession(song: song, record: record, settings: .standard).song
    }

    /// Returns the seconds of the recording at which the fills and the section of the drummer start.
    private static func places(in song: Song) -> [Double] {
        let sections = song.sections.filter { section in section.name == "Quiet" }
        return (song.spots.map(\.range) + sections.map(\.range)).map { range in
            song.tempoMap.seconds(at: range.lowerBound) + song.placement.audioOffset
        }
    }

    @Test(
        "[SR-258566/AK-nkkm] keeps the changes at their bars of the recording when a longer MIDI file comes",
        arguments: [(4.1, 2.1), (4.1, 2.16), (4.2, 2.14), (1, -1), (0, -2), (-3, -5)] as [(Double, Double)]
    )
    func longerFile(oldStart: Double, newStart: Double) {
        let old = Self.changed(Self.sketch.song(startingAt: oldStart))
        let new = Self.replaced(old, with: Sketch.laterSections.song(startingAt: newStart))
        let pairs = zip(Self.places(in: old.song), Self.places(in: new))

        #expect(old.song.spots.count == 1)
        #expect(new.spots.count == 1)
        #expect(new.sections.count { section in section.name == "Quiet" } == 1)
        #expect(pairs.allSatisfy { first, second in abs(first - second) < Self.audibleError })
    }

    @Test(
        "[SR-258566/AK-q3ps] keeps the changes at their bars whatever comes before the first bar",
        arguments: [
            (sketch.song(startingAt: 2), Sketch.pickedUpSections.song(startingAt: 0.5)),
            (Sketch.pickedUpSections.song(startingAt: 0.5), sketch.song(startingAt: 2)),
            (sketch.song(startingAt: 20), Sketch.slowlyStartedSections.song(startingAt: 0))
        ] as [(Song, Song)]
    )
    func otherStart(song: Song, later: Song) {
        let old = Self.changed(song)
        let new = Self.replaced(old, with: later)

        #expect(new.spots.count == later.spots.count - 1)
        #expect(new.sections.map(\.name).suffix(4) == ["Verse", "Quiet", "Chorus", "Verse"])
        #expect(Self.places(in: new) == Self.places(in: old.song))
    }

    @Test(
        "[SR-258566/AK-xbh8] keeps the sections when the song gets another tempo",
        arguments: [110, 130],
        [3, 12]
    )
    func otherTempo(tempo: Int, emptyBars: Double) {
        let old = Self.changed(Self.sketch.song(startingAt: emptyBars * 2)).after(.removeSectionStart(4))
        var sketch = Self.sketch
        sketch.tempos = [0: tempo]
        let new = Self.replaced(old, with: sketch.song(startingAt: emptyBars * 240 / Double(tempo)))

        #expect(new.sections.map(\.name) == [nil, "Verse", "Quiet", "Chorus"])
        #expect(new.sections.map(\.bars) == old.song.sections.map(\.bars))
    }

    @Test(
        "[SR-258566/AK-nkkm] keeps the changes at their bars if only a former comparison knew the place",
        arguments: [[sure], [sure, .unknown], [sure, likely, .unknown], [likely], [likely, .unknown]]
    )
    func knownPlace(comparisons: [AudioAlignment]) {
        let placement = comparisons.reduce(SongPlacement.unmeasured) { last, found in
            SongPlacement(of: found, for: Self.sketch.song, after: last)
        }
        let song = Self.sketch.song.with(edits: .unchanged, placement: placement)
        let old = Self.changed(song)
        let new = Self.replaced(old, with: Sketch.laterSections.song(startingAt: 4))

        #expect(new.spots.map(\.id) == old.song.spots.map(\.id))
        #expect(new.sections.first { section in section.name == "Quiet" }?.bars.lowerBound == 7)
    }

    @Test("[SR-258566/AK-nkkm] keeps the changes at their bars after the drummer moved the strokes")
    func placeByHand() {
        let moved = PracticeSession.new(Self.sketch.song).after(.moveStrokes(.bars(3))).song
        let old = Self.changed(moved)
        let new = Self.replaced(old, with: Sketch.laterSections.song(startingAt: 4))

        #expect(new.spots.map(\.id) == old.song.spots.map(\.id))
    }

    @Test(
        "[SR-258566/AK-s48h] moves the changes with the strokes if nobody knew their place",
        arguments: [.unmeasured, .notFound] as [PlacementSource]
    )
    func unknownPlace(source: PlacementSource) {
        let placement = SongPlacement(leadIn: 0, audioOffset: 0.11, source: source)
        let old = Self.changed(Self.sketch.song.with(edits: .unchanged, placement: placement))
        let new = Self.replaced(old, with: Self.sketch.song(startingAt: 6))

        #expect(old.song.spots.map(\.barIndex) == [15])
        #expect(new.spots.map(\.barIndex) == [18])
        #expect(new.sections.first { section in section.name == "Quiet" }?.bars.lowerBound == 7)
    }

    @Test("[SR-258566/AK-pg02] forgets a section start that comes before the song")
    func lostBar() {
        let session = Self.changed(Self.sketch.song(startingAt: -10))
        var shorter = Self.sketch
        shorter.bars.removeFirst(6)
        shorter.markers = [2: "Chorus"]
        let new = Self.replaced(session, with: shorter.song(startingAt: 2))

        #expect(new.sections.map(\.name) == [nil, "Chorus"])
    }
}
