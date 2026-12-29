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

    /// Returns the song with another section four bars after the first marker and without its last one.
    private static func changed(_ song: Song) -> PracticeSession {
        let verse = song.score.markers[0].position
        return PracticeSession.placed(song).after(
            .addSectionStart(verse.advanced(by: sketch.start(ofBar: 4).ticks), name: "Quiet"),
            .removeSectionStart(song.sections.count)
        )
    }

    /// Returns the song after a new MIDI file took the place of the old one.
    private static func replaced(_ session: PracticeSession, with song: Song) -> Song {
        var record = session.record
        record.follow(song, after: session.song)
        return PracticeSession(song: song, record: record, settings: .standard).song
    }

    /// Returns the seconds of the recording at which the sections with a name start.
    private static func starts(in song: Song) -> [Double] {
        song.sections.filter { section in section.name != nil }.map { section in
            song.tempoMap.seconds(at: section.range.lowerBound) + song.placement.audioOffset
        }
    }

    @Test(
        "[SR-258566/AK-nkkm] keeps the changes at their bars of the recording when a longer MIDI file comes",
        arguments: [(4.1, 2.1), (4.1, 2.16), (4.2, 2.14), (1, -1), (0, -2), (-3, -5)] as [(Double, Double)]
    )
    func longerFile(oldStart: Double, newStart: Double) {
        let old = Self.changed(Self.sketch.song(startingAt: oldStart))
        let new = Self.replaced(old, with: Sketch.laterSections.song(startingAt: newStart))
        let pairs = zip(Self.starts(in: old.song), Self.starts(in: new))

        #expect(old.song.sections.compactMap(\.name) == ["Verse", "Quiet", "Chorus"])
        #expect(new.sections.compactMap(\.name) == ["Verse", "Quiet", "Chorus"])
        #expect(pairs.allSatisfy { first, second in abs(first - second) < Self.audibleError })
    }

    @Test(
        "[SR-258566/AK-q3ps] keeps the changes at their bars whatever comes before the first bar",
        arguments: [
            (sketch.song(startingAt: 2), Sketch.pickedUpSections.song(startingAt: 0.5)),
            (Sketch.pickedUpSections.song(startingAt: 0.5), sketch.song(startingAt: 2)),
            (sketch.song(startingAt: 20), Sketch.slowlyStartedSections.song(startingAt: 0)),
            (Sketch.slowlyStartedSections.song(startingAt: 0), sketch.song(startingAt: 20))
        ] as [(Song, Song)]
    )
    func otherStart(song: Song, later: Song) {
        let old = Self.changed(song)
        let new = Self.replaced(old, with: later)

        #expect(new.sections.map(\.name).suffix(3) == ["Verse", "Quiet", "Chorus"])
        #expect(Self.starts(in: new) == Self.starts(in: old.song))
    }

    @Test(
        "[SR-258566/AK-xbh8] keeps the sections when the song gets another tempo",
        arguments: [110, 130],
        [3, 12]
    )
    func otherTempo(tempo: Int, emptyBars: Double) {
        let old = Self.changed(Self.sketch.song(startingAt: emptyBars * 2))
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
        let old = Self.changed(Self.sketch.song.with(edits: .unchanged, placement: placement))
        let new = Self.replaced(old, with: Sketch.laterSections.song(startingAt: 4))

        #expect(new.sections.map(\.name) == [nil, "Verse", "Quiet", "Chorus"])
        #expect(new.sections.map(\.bars) == old.song.sections.map(\.bars))
    }

    @Test("[SR-258566/AK-nkkm] keeps the changes at their bars after the drummer moved the strokes")
    func placeByHand() {
        let moved = PracticeSession.new(Self.sketch.song).after(.moveStrokes(.bars(3))).song
        let old = Self.changed(moved)
        let new = Self.replaced(old, with: Sketch.laterSections.song(startingAt: 4))

        #expect(new.sections.map(\.name) == [nil, "Verse", "Quiet", "Chorus"])
        #expect(new.sections.map(\.bars) == old.song.sections.map(\.bars))
    }

    @Test(
        "[SR-258566/AK-s48h] moves the changes with the strokes if nobody knew their place",
        arguments: [.unmeasured, .notFound] as [PlacementSource]
    )
    func unknownPlace(source: PlacementSource) {
        let placement = SongPlacement(leadIn: 0, audioOffset: 0.11, source: source)
        let old = Self.changed(Self.sketch.song.with(edits: .unchanged, placement: placement))
        let new = Self.replaced(old, with: Self.sketch.song(startingAt: 6))

        #expect(old.song.sections.map(\.bars) == [0..<4, 4..<8, 8..<24])
        #expect(new.sections.map(\.name) == [nil, "Verse", "Quiet", "Chorus"])
        #expect(new.sections.map(\.bars) == [0..<3, 3..<7, 7..<11, 11..<27])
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
