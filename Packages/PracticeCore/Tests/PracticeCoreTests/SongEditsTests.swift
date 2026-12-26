import Testing

@testable import PracticeCore

/// Checks how the changes of the drummer show in a song.
@Suite
struct SongEditsTests {
    private static let sketch: Sketch = .threeSections

    /// Returns the song after a change.
    private static func song(changing change: (inout SongEdits) -> Void) -> Song {
        var edits = SongEdits.unchanged
        change(&edits)
        return sketch.song.with(edits: edits)
    }

    @Test("[SR-6e1a25/AK-yt84] adds a loop of the drummer in the order of the song")
    func loop() {
        let range = Self.sketch.start(ofBar: 2)..<Self.sketch.start(ofBar: 4)
        let song = Self.song { edits in edits.loops = [range] }

        #expect(song.spots.map(\.kind) == [.loop, .fill, .fill])
        #expect(song.spots.first?.range == range)
        #expect(song.spots.first?.barIndex == 2)
        #expect(song.spots.map(\.number) == [1, 1, 2])
    }

    @Test("[SR-6e1a25/AK-vh3f] gives an added loop other bars")
    func movedLoop() {
        let bars = (2...5).map(Self.sketch.start(ofBar:))
        let old = SpotID(kind: .loop, range: bars[0]..<bars[2])
        let new = SpotID(kind: .loop, range: bars[0]..<bars[3])
        let session = PracticeSession.new(Self.sketch.song)
            .after(.addLoop(bars[0]..<bars[2]), .setTempo(65), .setStage(.song))
        let moved = session.after(.replaceLoop(old, with: bars[0]..<bars[3]))

        #expect(moved.song.spots.filter { spot in spot.kind == .loop }.map(\.id) == [new])
        #expect(moved.target == .fill(spot: new))
        #expect(moved.tempo == 65)
        #expect(moved.after(.replaceLoop(new, with: bars[0]..<bars[3])).record == moved.record)
        #expect(session.after(.replaceLoop(new, with: bars[0]..<bars[3])) == session)
    }

    @Test("[SR-6e1a25/AK-mvkk] shows no loop that lies behind the end of the song")
    func loopOutside() {
        let end = Self.sketch.song.end
        let late = end.advanced(by: 1)
        var record = SongRecord.new
        record.edits.loops = [end..<late, Self.sketch.start(ofBar: 23)..<late]
        let session = PracticeSession(song: Self.sketch.song, record: record, settings: .standard)
        let loops = session.song.spots.filter { spot in spot.kind == .loop }

        #expect(loops.map(\.range) == [Self.sketch.start(ofBar: 23)..<end])
        #expect(session.after(.removeSpot(loops[0].id)).song.spots == Self.sketch.song.spots)
    }

    @Test("[SR-6e1a25/AK-w33n] leaves out a fill that the drummer removed")
    func removedFill() {
        let spots = Self.sketch.song.spots
        let session = PracticeSession.new(Self.sketch.song).after(.removeSpot(spots[0].id))

        #expect(session.song.spots.map(\.id) == [spots[1].id])
        #expect(session.song.spots.first?.number == 1)
        #expect(session.after(.restoreSpots).song.spots == spots)
    }

    @Test("[SR-6e1a25/AK-k38g] adds, renames and removes the start of a section")
    func markers() {
        let song = PracticeSession.new(Self.sketch.song)
            .after(
                .addSectionStart(Self.sketch.start(ofBar: 4), name: "Quiet"),
                .addSectionStart(Self.sketch.start(ofBar: 8), name: "Loud"),
                .removeSectionStart(3)
            )
            .song

        #expect(song.sections.map(\.name) == ["Verse", "Quiet", "Loud"])
        #expect(song.sections.map(\.bars) == [0..<4, 4..<8, 8..<24])
    }

    @Test("[SR-258566/AK-kky4] keeps the changes when the song is exported again")
    func newExport() {
        let old = Self.song { edits in
            edits.removedSpots = [Self.sketch.song.spots[0].id]
            edits.loops = [Self.sketch.start(ofBar: 2)..<Self.sketch.start(ofBar: 4)]
        }
        var sketch = Self.sketch
        sketch.tempos = [0: 90]
        sketch.bars[5] = Sketch.otherGroove
        let new = Song(score: sketch.score, audioDuration: nil, edits: old.edits)

        #expect(new.spots.map(\.id) == old.spots.map(\.id))
    }
}
