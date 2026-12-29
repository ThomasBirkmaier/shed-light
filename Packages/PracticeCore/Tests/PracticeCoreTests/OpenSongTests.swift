import Testing

@testable import PracticeCore

/// Checks that a song opens as the drummer left it.
@Suite
struct OpenSongTests {
    private static let sketch: Sketch = .threeSections

    /// A session with the whole of this song.
    private static let new: PracticeSession = .new(sketch.song)

    /// Returns the session after the drummer closed the song and opened it again.
    private static func reopened(_ session: PracticeSession) -> PracticeSession {
        PracticeSession(song: sketch.song, record: session.record, settings: .standard)
    }

    @Test("[SR-085b4c/AK-y68s] brings back the loops and the place without playing")
    func reopen() {
        let place = Self.sketch.start(ofBar: 7).advanced(by: 100)
        let left = Self.new.after(
            .loopBars(6..<8),
            .selectSection(0),
            .togglePlayback,
            .reach(place),
            .togglePlayback
        )
        let opened = Self.reopened(left)

        #expect(opened == left)
        #expect(!opened.isPlaying)
        #expect(opened.position == place)
        #expect(opened.loopBars == 0..<8)
        #expect(opened.marking == Marking(bars: 6..<8, isOn: true))
        #expect(opened.after(.togglePlayback).round.start == place)
        #expect(Self.reopened(left.after(.releaseLoop, .releaseLoop)).stage == .song)
    }

    @Test("[SR-085b4c/AK-zkss] opens at the place at which the drummer last did something")
    func openAfterPlaying() {
        let start = Self.sketch.start(ofBar: 4)
        let playing = Self.new.after(.goTo(start), .togglePlayback, .reach(Self.sketch.start(ofBar: 7)))

        #expect(Self.reopened(playing).position == start)
        #expect(!Self.reopened(playing).isPlaying)
    }

    @Test("[SR-085b4c/AK-h7bb] keeps the record while only the music goes on")
    func record() {
        let stopped = Self.new.after(
            .loopBars(6..<9), .togglePlayback, .reach(Self.sketch.start(ofBar: 7)), .togglePlayback
        )
        let playing = stopped.after(.togglePlayback)
        let later = playing.after(.reach(Self.sketch.start(ofBar: 8)), .finishRound)

        #expect(later.round != playing.round)
        #expect(later.record == playing.record)
        #expect(later.after(.reach(Self.sketch.start(ofBar: 7)), .stepTempo(-1)).record != playing.record)
    }

    @Test("[SR-085b4c/AK-xh2x] opens a song that is over at its start")
    func openAfterEnd() {
        let over = Self.new.after(.goTo(Self.sketch.start(ofBar: 4)), .togglePlayback, .finishRound)

        #expect(!over.isPlaying)
        #expect(Self.reopened(over).position == .zero)
    }

    @Test("[SR-085b4c/AK-r4z1] repeats the last bar if the song no longer has the marked ones")
    func shorterSong() {
        let left = Self.new.after(.loopBars(20..<22), .goTo(Self.sketch.start(ofBar: 21)), .toggleLoop(.zero))
        let shorter = Sketch(bars: Sketch.phrase).song
        let opened = PracticeSession(song: shorter, record: left.record, settings: .standard)

        #expect(left.stage == .marking)
        #expect(opened.loopBars == 7..<8)
        #expect(opened.position == opened.loop.lowerBound)
        #expect(opened.after(.releaseLoop, .togglePlayback).position == opened.position)
    }

    @Test("[SR-085b4c/AK-knf3] opens a whole song at its end if it no longer has the place")
    func shorterWholeSong() {
        let left = Self.new.after(.goTo(Self.sketch.start(ofBar: 21)))
        let shorter = Sketch(bars: Sketch.phrase).song
        let opened = PracticeSession(song: shorter, record: left.record, settings: .standard)

        #expect(opened.position == shorter.end)
        #expect(opened.after(.togglePlayback).position == .zero)
    }
}
