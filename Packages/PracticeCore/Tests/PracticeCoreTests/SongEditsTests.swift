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

    @Test("[SR-6e1a25/AK-t984] goes on with a loop that a change of the song leaves as it is")
    func changedElsewhere() {
        let spots = Self.sketch.song.spots
        let playing = PracticeSession.new(Self.sketch.song)
            .after(.loopBars(14..<17), .togglePlayback, .reach(Self.sketch.start(ofBar: 15)))
        let changes: [PracticeAction] = [
            .removeSpot(spots[0].id), .addSectionStart(Self.sketch.start(ofBar: 4), name: "Quiet")
        ]
        for change in changes {
            var session = playing
            let effect = session.handle(change)

            #expect(effect == .nothing)
            #expect(session.song != playing.song)
            #expect(session.loop == playing.loop)
            #expect(session.section.name == "Chorus")
            #expect(session.round == playing.round)
            #expect(session.position == playing.position)
        }
    }

    @Test("[SR-6e1a25/AK-jjtg] brings back a joined section as a whole")
    func joinedSection() {
        let joined = PracticeSession.new(Self.sketch.song)
            .after(.selectSection(1), .releaseLoop, .removeSectionStart(1))

        #expect(joined.stage == .song)
        #expect(joined.after(.toggleLoop(.zero)).loopBars == 0..<16)
    }

    @Test("[SR-6e1a25/AK-fmjq] goes on in the first part when the drummer splits a joined section")
    func splitSection() {
        let playing = PracticeSession.new(Self.sketch.song).after(
            .selectSection(1),
            .togglePlayback,
            .reach(Self.sketch.start(ofBar: 9)),
            .removeSectionStart(1),
            .startOver,
            .reach(Self.sketch.start(ofBar: 2))
        )
        var split = playing
        let effect = split.handle(.addSectionStart(Self.sketch.start(ofBar: 8), name: "Chorus"))

        #expect(playing.loopBars == 0..<16)
        #expect(effect == .move)
        #expect(split.position == playing.position)
        #expect(split.loopBars == 0..<8)
    }

    @Test("[SR-258566/AK-kky4] keeps the changes when the song is exported again")
    func newExport() {
        let old = Self.song { edits in
            edits.removedSpots = [Self.sketch.song.spots[0].id]
        }
        var sketch = Self.sketch
        sketch.tempos = [0: 90]
        sketch.bars[5] = Sketch.otherGroove
        let new = Song(score: sketch.score, audioDuration: nil, edits: old.edits)

        #expect(new.spots.map(\.id) == [Self.sketch.song.spots[1].id])
        #expect(new.spots.map(\.id) == old.spots.map(\.id))
    }
}
