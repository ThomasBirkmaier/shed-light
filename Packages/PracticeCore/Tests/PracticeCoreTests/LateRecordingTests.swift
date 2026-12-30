import Testing

@testable import PracticeCore

/// Checks what happens to a song when the app learns about its recordings only after it opened the song.
@Suite
struct LateRecordingTests {
    /// The length of a bar of the sketch in seconds.
    private static let bar: Double = 2

    /// Three sections of eight bars at 120 beats per minute.
    private static let sketch: Sketch = .threeSections

    /// The number of bars of the sketch.
    private static let barCount: Int = sketch.bars.count

    /// The place at which the drummer has stopped.
    private static let place: Position = sketch.start(ofBar: 4)

    @Test(
        "[SR-6f5b71/AK-zr1v] ends the song with its recordings",
        arguments: [
            [.goTo(place)], [.goTo(place), .togglePlayback], [.loopBars(3..<6), .goTo(place), .startOver],
            [.loopBars(3..<6), .togglePlayback]
        ] as [[PracticeAction]])
    func followsRecordings(actions: [PracticeAction]) {
        var start = PracticeSession.new(Self.sketch.song)
        for action in actions {
            start = start.after(action)
        }
        var session = start
        session.setRecordingDuration(Double(Self.barCount + 2) * Self.bar)

        #expect(session.song.practiceBars.count == Self.barCount + 2)
        #expect(session.isPlaying == start.isPlaying)
        #expect(session.position == start.position)
        #expect(session.round.start == start.round.start)
        #expect(session.marking == start.marking)
        #expect(session.stage == start.stage)
        #expect(session.record == start.record)

        session.setRecordingDuration(nil)
        #expect(session == start)
    }

    @Test(
        "[SR-6f5b71/AK-zr1v] ends the song with shorter recordings, but not before its last stroke",
        arguments: [(2, 2), (0, 0), (-3, 0)])
    func followsShorterRecordings(added: Int, kept: Int) {
        let song = Self.sketch.song.with(audioDuration: Double(Self.barCount + 4) * Self.bar)
        let start = PracticeSession.new(song).after(.goTo(Self.place), .togglePlayback)
        #expect(start.song.practiceBars.count == Self.barCount + 4)
        var session = start
        session.setRecordingDuration(Double(Self.barCount + added) * Self.bar)

        #expect(session.song.practiceBars.count == Self.barCount + kept)
        #expect(session.isPlaying)
        #expect(session.position == start.position)
        #expect(session.round.start == start.round.start)
    }

    @Test("[SR-6f5b71/AK-zr1v] changes nothing if the recordings are as long as before")
    func keepsSong() {
        let song = Self.sketch.song.with(audioDuration: Double(Self.barCount) * Self.bar)
        let start = PracticeSession.new(song).after(.goTo(Self.place), .togglePlayback)
        var session = start
        session.setRecordingDuration(song.audioDuration)

        #expect(session == start)
    }

    @Test("[SR-6f5b71/AK-zr1v] counts in a started song also after its recordings are known")
    func countsIn() {
        let settings = PracticeSettings.changed { settings in settings.countInBars = 1 }
        var session = PracticeSession(song: Self.sketch.song, record: .new, settings: settings)
        _ = session.handle(.togglePlayback)
        session.setRecordingDuration(Double(Self.barCount + 1) * Self.bar)

        #expect(session.round.countInBeats == 4)
    }

    @Test("[SR-4c4e64/AK-dskk] counts a waiting song in as the drummer wants it before the first sound")
    func renewsStart() {
        var session = PracticeSession.new(Self.sketch.song).after(.goTo(Self.place), .togglePlayback)
        let settings = PracticeSettings.changed { settings in settings.countInBars = 1 }
        _ = session.handle(.setSettings(settings))
        #expect(session.round.countInBeats == 0)

        session.renewStart()
        #expect(session.round.countInBeats == 4)
        #expect(session.round.start == Self.place)
        #expect(session.position == Self.place)
        #expect(session.isPlaying)
    }

    @Test("[SR-4c4e64/AK-n7xq] prepares no start for a song that stands still")
    func keepsStandingSong() {
        let start = PracticeSession.new(Self.sketch.song).after(.goTo(Self.place))
        var session = start
        session.renewStart()

        #expect(session == start)
    }
}
