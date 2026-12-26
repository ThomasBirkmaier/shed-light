import Testing

@testable import PracticeCore

/// Checks how the drummer takes back a shift of the strokes or confirms their place.
@Suite
struct RestoredStrokesTests {
    /// The error in seconds that calculating can bring.
    private static let tolerance: Double = 1e-6

    private static let sketch: Sketch = .fastSections

    private static let sure: AudioAlignment = .init(offset: 6.1, isFound: true, isReliable: true)

    private static let likely: AudioAlignment = .init(offset: 6.1, isFound: true, isReliable: false)

    /// Returns the song with another section after the given comparisons of its recording.
    private static func session(after comparisons: [AudioAlignment]) -> PracticeSession {
        var record = SongRecord.new
        record.placement = comparisons.reduce(.unmeasured) { last, found in
            SongPlacement(of: found, for: sketch.song, after: last)
        }
        return PracticeSession(song: sketch.song, record: record, settings: .standard)
            .after(.addSectionStart(sketch.start(ofBar: 9), name: "Quiet"))
    }

    /// Returns the session after the app stored the song and opened it again.
    private static func reopened(_ session: PracticeSession) throws -> PracticeSession {
        let record = try StorageTests.reread(session.record)
        return PracticeSession(song: sketch.song, record: record, settings: .standard)
    }

    @Test("[SR-c10db6/AK-jn7n] tells how far the drummer moved the strokes")
    func distance() throws {
        let session = PracticeSession.new(Self.sketch.song)
        let moved = session.after(.moveStrokes(.beats(-1)), .moveStrokes(.milliseconds(82)))
        let shift = try #require(moved.record.placement.handShift)

        #expect(session.record.placement.handShift == nil)
        #expect(abs(shift + 0.293) < Self.tolerance)
    }

    @Test(
        "[SR-c10db6/AK-nhb2] takes back every shift",
        arguments: [[sure], [likely], [.unknown], [sure, .unknown], [sure, likely], []]
    )
    func undo(comparisons: [AudioAlignment]) throws {
        let session = Self.session(after: comparisons)
        let moved = session.after(.moveStrokes(.bars(1)), .moveStrokes(.milliseconds(-10)))
        let restored = try Self.reopened(moved).after(.restoreStrokes)

        #expect(moved.song.placement.source == .byHand)
        #expect(moved.song.sections.map(\.bars) != session.song.sections.map(\.bars))
        #expect(restored.record.placement == session.record.placement)
        #expect(restored.song == session.song)
    }

    @Test("[SR-c10db6/AK-qj17] lets the music go on if a small shift is taken back")
    func silentUndo() {
        let playing = Self.session(after: [Self.sure]).after(.loopBars(4..<6), .togglePlayback)
        var session = playing.after(.moveStrokes(.milliseconds(10)))
        let effect = session.handle(.restoreStrokes)

        #expect(effect == .nothing)
        #expect(session == playing)
    }

    @Test("[SR-c10db6/AK-t1r6] lets the drummer confirm a place", arguments: [[likely], [.unknown]])
    func confirm(comparisons: [AudioAlignment]) {
        let session = Self.session(after: comparisons)
        var confirmed = session
        let effect = confirmed.handle(.moveStrokes(.milliseconds(0)))

        #expect(effect == .nothing)
        #expect(confirmed.song.score == session.song.score)
        #expect(confirmed.song.placement.audioOffset == session.song.placement.audioOffset)
        #expect(confirmed.song.placement.source == .byHand)
        #expect(confirmed.song.placement.handShift == 0)
    }

    @Test(
        "[SR-c10db6/AK-std6] goes back to the place that the app found in a new version of the recording",
        arguments: [[sure], [sure, .unknown]],
        [6.1, 8.1]
    )
    func newRecording(comparisons: [AudioAlignment], second: Double) throws {
        let moved = Self.session(after: comparisons).after(.moveStrokes(.milliseconds(10))).record.placement
        let found = AudioAlignment(offset: second, isFound: true, isReliable: true)
        let next = SongPlacement(of: found, for: Self.sketch.song, after: moved)
        let shift = try #require(next.handShift)

        #expect(next.source == .byHand)
        #expect(abs(shift - 0.01) < Self.tolerance)
        #expect(next.restored(in: Self.sketch.score) == SongPlacement(of: found, for: Self.sketch.song))
    }

    @Test("[SR-c10db6/AK-x006] changes nothing if nobody moved the strokes")
    func nothing() {
        let session = Self.session(after: [Self.sure])
        var same = session
        let effect = same.handle(.restoreStrokes)

        #expect(effect == .nothing)
        #expect(same == session)
    }
}
