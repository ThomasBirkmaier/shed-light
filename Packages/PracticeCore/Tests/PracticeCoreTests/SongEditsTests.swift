import Testing

@testable import PracticeCore

/// Checks how the changes of the drummer show in a song.
@Suite
struct SongEditsTests {
    private static let sketch: Sketch = .threeSections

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
        let playing = PracticeSession.new(Self.sketch.song)
            .after(.loopBars(14..<17), .togglePlayback, .reach(Self.sketch.start(ofBar: 15)))
        var session = playing
        let effect = session.handle(.addSectionStart(Self.sketch.start(ofBar: 4), name: "Quiet"))

        #expect(effect == .nothing)
        #expect(session.song != playing.song)
        #expect(session.loop == playing.loop)
        #expect(session.section.name == "Chorus")
        #expect(session.round == playing.round)
        #expect(session.position == playing.position)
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
        let old = PracticeSession.new(Self.sketch.song)
            .after(.addSectionStart(Self.sketch.start(ofBar: 4), name: "Quiet"), .removeSectionStart(3))
        var sketch = Self.sketch
        sketch.tempos = [0: 90]
        sketch.bars[5] = Sketch.otherGroove
        var record = old.record
        record.follow(sketch.song, after: old.song)
        let new = PracticeSession(song: sketch.song, record: record, settings: .standard).song

        #expect(sketch.song.sections.map(\.name) == ["Verse", "Chorus", "Verse"])
        #expect(new.sections.map(\.name) == ["Verse", "Quiet", "Chorus"])
        #expect(new.sections.map(\.bars) == old.song.sections.map(\.bars))
    }

    @Test("[SR-6e1a25/AK-k38g] removes a start that the drummer added, and adds it again")
    func ownMarker() {
        let place = Self.sketch.start(ofBar: 4)
        let removed = PracticeSession.new(Self.sketch.song)
            .after(.addSectionStart(place, name: "Quiet"), .removeSectionStart(1))
        let again = removed.after(.addSectionStart(place, name: "Loud"))

        #expect(removed.song.sections == Self.sketch.song.sections)
        #expect(again.song.sections.map(\.name).prefix(2) == ["Verse", "Loud"])
        #expect(again.song.sections.map(\.bars) == [0..<4, 4..<8, 8..<16, 16..<24])
    }
}
