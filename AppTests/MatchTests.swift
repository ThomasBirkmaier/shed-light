import CoreGraphics
import Notation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks that a finger moves the notes against their recording.
@Suite("Notes against the recording")
struct MatchTests {
    /// The page of the song that comes with the app.
    private let table: MatchTable = .init()

    /// The place of the notes in the recording.
    private var placement: SongPlacement { table.session.song.placement }

    /// The length of the empty bars before the notes in seconds.
    private var emptySeconds: Double {
        table.session.song.tempoMap.seconds(at: Position(ticks: placement.leadIn))
    }

    /// Goes to the start of a bar, counted from 1.
    private func goTo(bar number: Int) {
        table.rehearsal.model.send(.goTo(table.session.song.practiceBars[number - 1].range.lowerBound))
        table.run(for: 0.1)
    }

    @Test("[SR-c557c6/AK-d5tc] moves through the song with a finger on the recording")
    func scrubs() {
        goTo(bar: 9)
        let start: Double = table.surface.camera.scene.place

        table.drag(from: MatchTable.onSound, by: CGSize(width: -150, height: 0))

        #expect(abs(table.surface.camera.scene.place - start - 1) < 0.01)
        #expect(placement.source == .unmeasured)
        #expect(!table.session.isPlaying)
    }

    @Test(
        "[SR-c557c6/AK-h8ym] shifts the notes with a finger on them while the recording stays under the stick"
    )
    func shifts() {
        goTo(bar: 9)
        let second: Double = table.second
        let place: Double = table.surface.camera.scene.place

        table.press(at: MatchTable.onNotes, by: CGSize(width: 15, height: 0))
        #expect(abs(table.second - second) < 0.001)
        #expect(abs(table.surface.camera.scene.place - place + 0.1) < 0.001)
        #expect(table.match.words?.warning == "100 ms later.")
        table.lift()
        #expect(table.match.words?.text == "Set by hand: 100 ms later.")

        #expect(abs(placement.audioOffset - 0.1) < 1e-4)
        #expect(placement.source == .byHand)
        #expect(abs(table.second - second) < 0.001)
        #expect(!table.session.isPlaying)
    }

    @Test("[SR-c557c6/AK-w3gz] shifts the sound a few times a second while the song plays")
    func shiftsSound() {
        goTo(bar: 9)
        table.match.handle(.tap(time: 0))
        table.run(for: 1)

        table.press(at: MatchTable.onNotes, by: CGSize(width: -30, height: 0))
        table.run(for: 0.2)
        #expect(abs(table.rehearsal.player.offset + 0.2) < 1e-4)
        #expect(table.session.isPlaying)
        #expect(placement.source == .byHand)
        table.surface.cancel()
        table.run(for: 0.1)

        #expect(abs(table.rehearsal.player.offset) < 1e-4)
        #expect(table.rehearsal.player.startCount == 1)
        // Nobody has checked the place.
        #expect(placement.source == .unmeasured)
    }

    @Test(
        "[SR-c557c6/AK-w3gz] is as unsure of the place as before when the finger ends where it began",
        arguments: [0, 0.2], [true, false]
    )
    func keepsDoubt(wait: Double, isCancelled: Bool) {
        goTo(bar: 9)
        table.match.handle(.tap(time: 0))
        table.run(for: 1)
        table.match.handle(.preview(.moveStrokes(.milliseconds(-200)), finger: .zero))
        table.run(for: 0.2)
        #expect(placement.source == .byHand)

        table.match.handle(.preview(.moveStrokes(.milliseconds(0)), finger: .zero))
        table.run(for: wait)
        table.match.handle(isCancelled ? .cancel : .perform(.moveStrokes(.milliseconds(0))))
        table.run(for: 0.1)

        #expect(abs(table.rehearsal.player.offset) < 1e-4)
        #expect(placement.source == .unmeasured)
    }

    @Test("[SR-c557c6/AK-w3gz] goes back to the place that the drummer set before")
    func keepsEarlierShift() {
        goTo(bar: 9)
        table.match.shift(by: .milliseconds(300))
        table.match.handle(.tap(time: 0))
        table.run(for: 1)

        table.press(at: MatchTable.onNotes, by: CGSize(width: -30, height: 0))
        table.run(for: 0.2)
        table.surface.cancel()
        table.run(for: 0.1)

        #expect(abs(placement.audioOffset - 0.3) < 1e-4)
        #expect(placement.source == .byHand)
    }

    @Test("[SR-c557c6/AK-d5tc] stops a song that plays at its end if the finger goes beyond it")
    func scrubsToEnd() {
        goTo(bar: 9)
        table.match.handle(.tap(time: 0))
        table.run(for: 1)

        table.surface.camera.scale = MatchCamera.scales.lowerBound
        table.drag(from: MatchTable.onSound, by: CGSize(width: -8_000, height: 0))

        #expect(!table.session.isPlaying)
        #expect(table.session.song.isOver(at: table.session.position))
    }

    @Test(
        "[SR-c557c6/AK-k6jx] makes the picture larger with a finger that goes up, within limits"
    )
    func zooms() {
        table.drag(from: MatchTable.onNotes, by: CGSize(width: 0, height: -110))
        #expect(abs(table.surface.camera.scale - 150 * 2.718) < 0.2)

        table.drag(from: MatchTable.onNotes, by: CGSize(width: 0, height: -900))
        #expect(table.surface.camera.scale == 1_600)
        #expect(table.surface.camera.x(of: 0.001) - table.surface.camera.x(of: 0) > 1)

        table.drag(from: MatchTable.onSound, by: CGSize(width: 0, height: 900))
        #expect(table.surface.camera.scale == 16)
        table.surface.camera.size.width = 375
        let visible: Range<Double> = table.surface.camera.visible
        #expect(visible.upperBound - visible.lowerBound > 20)
    }

    @Test("[SR-c557c6/AK-r2hb] starts and stops the song with a tap")
    func taps() {
        goTo(bar: 9)
        let start: Double = table.surface.camera.scene.place
        table.surface.begin(1, at: MatchTable.onSound, time: 0)
        table.lift()
        #expect(table.session.isPlaying)
        table.run(for: 1)
        let end: Double = table.surface.camera.scene.place
        #expect(abs(end - start - 1) < 0.05)

        table.surface.begin(1, at: MatchTable.onNotes, time: 0)
        table.lift()
        table.run(for: 1)

        #expect(!table.session.isPlaying)
        #expect(abs(table.surface.camera.scene.place - end) < 0.05)
    }

    @Test(
        "[SR-0e0108/AK-b2kf] opens one bar before the first fill, and leaves a started song where it is"
    )
    func opens() throws {
        let song: PracticeCore.Song = table.session.song
        let fill: Int = song.practiceBarIndex(at: try #require(song.spots.first).range.lowerBound)
        table.match.open()
        #expect(table.session.position == song.practiceBars[fill - 1].range.lowerBound)
        #expect(table.session.stage == .song)

        goTo(bar: 3)
        table.match.open()

        #expect(table.session.position == song.practiceBars[2].range.lowerBound)
    }

    @Test("[SR-0e0108/AK-b2kf] plays the whole song although a section repeats in marked bars")
    func releasesAllLoops() {
        table.rehearsal.model.send(.loopBars(2..<4))
        table.rehearsal.model.send(.selectSection(0))
        goTo(bar: 4)
        table.match.handle(.tap(time: 0))
        table.run(for: 0.5)
        let place: PracticeCore.Position = table.rehearsal.model.place

        table.match.open()
        table.run(for: 0.1)

        #expect(table.session.stage == .song)
        #expect(table.session.isPlaying)
        #expect(abs(table.rehearsal.model.place.sixteenths - place.sixteenths) < 4)
    }

    @Test("[SR-c557c6/AK-qdkk] gives the song other empty bars after a long way of the finger")
    func shiftsFar() {
        table.surface.camera.scale = MatchCamera.scales.lowerBound
        let byBars: MatchTable = .init()
        byBars.match.shift(by: .bars(4))
        let bars: SongPlacement = byBars.session.song.placement
        let seconds: Double = byBars.session.song.tempoMap.seconds(at: Position(ticks: bars.leadIn))
        goTo(bar: 9)
        let second: Double = table.second

        let way: Double = seconds * table.surface.camera.scale
        table.drag(from: MatchTable.onNotes, by: CGSize(width: way, height: 0))
        #expect(placement.leadIn == bars.leadIn)
        #expect(abs(placement.audioOffset) < 0.001)
        #expect(abs(table.second - second) < 0.001)
        #expect(table.match.words?.offer == .undo)

        table.drag(from: MatchTable.onNotes, by: CGSize(width: -way, height: 0))
        #expect(placement.leadIn == 0)
        #expect(abs(placement.audioOffset) < 0.001)
    }

    @Test("[SR-c557c6/AK-qdkk] lets a song that plays go on at the same beat after a long way of the finger")
    func shiftsFarWhilePlaying() {
        goTo(bar: 9)
        table.match.handle(.tap(time: 0))
        table.run(for: 1)
        table.surface.camera.scale = MatchCamera.scales.lowerBound

        table.press(at: MatchTable.onNotes, by: CGSize(width: 64, height: 0))
        #expect(placement.leadIn == 0)
        #expect(table.rehearsal.player.startCount == 1)
        let beat: Double = table.surface.camera.scene.place - emptySeconds
        table.lift()

        #expect(placement.leadIn > 0)
        #expect(table.session.isPlaying)
        #expect(table.rehearsal.player.offset == placement.audioOffset)
        #expect(abs(table.surface.camera.scene.place - emptySeconds - beat) < 0.05)
    }

    @Test("[SR-c557c6/AK-t7qs] goes on at the same beat after a shift by a bar")
    func shiftsBar() {
        goTo(bar: 9)
        table.match.handle(.tap(time: 0))
        table.run(for: 1)
        let bar: Int = table.session.song.practiceBarIndex(at: table.rehearsal.model.place)

        table.match.shift(by: ShiftStep.bar.shift(1))
        table.run(for: 0.1)

        #expect(table.session.isPlaying)
        #expect(table.session.song.practiceBarIndex(at: table.rehearsal.model.place) == bar + 1)
        #expect(table.rehearsal.player.offset == placement.audioOffset)
    }

    @Test("[SR-0e0108/AK-p4wn] puts the lines of the bars and the beats where the notes are")
    func drawsLines() {
        goTo(bar: 9)
        let song: PracticeCore.Song = table.session.song
        let drawing: MatchDrawing = .init(camera: table.surface.camera)

        let lines: MatchDrawing.Lines = drawing.lines(of: song)

        #expect(lines.bars.contains { x in abs(x - 200) < 0.01 })
        #expect(lines.beats.count >= 2)
        #expect(lines.beats.allSatisfy { beat in !lines.bars.contains { bar in abs(bar - beat) < 1 } })
        #expect(drawing.bars(of: song).contains(8))
    }

    @Test(
        "[SR-0e0108/AK-x7dq] lets the bars of the recording keep their heights while the picture runs"
    )
    func drawsSound() throws {
        var outline: SoundOutline = .init()
        // A hit after one second, and a softer one after two.
        for level: Float in [0, 0.8, 0.2, 0] {
            let samples: [Float] = (0..<48_000).map { index in index < 480 ? level : 0 }
            outline.append(left: samples, right: samples)
        }
        var camera: MatchCamera = .init(size: CGSize(width: 600, height: 264))
        camera.scene = MatchScene(place: 0.5, offset: 1)

        let first: [Notation.Box] = MatchDrawing(camera: camera).sound(of: outline)
        camera.scene = MatchScene(place: 0.503, offset: 1)
        let second: [Notation.Box] = MatchDrawing(camera: camera).sound(of: outline)

        let loudest: Notation.Box = try #require(first.max { one, other in one.height < other.height })
        #expect(abs(loudest.x - 225) < 1)
        #expect(first.map(\.height) == second.map(\.height))
        #expect(abs(first[0].x - second[0].x - 0.45) < 0.001)
        #expect(abs(try #require(first.last).height / loudest.height - 0.25) < 0.01)
    }

    @Test(
        "[SR-0e0108/AK-n9rv] lets the drummer hear what is mute or turned down, at its own loudness if it has one"
    )
    func soundsAll() {
        var settings: SoundSettings = .init()
        settings.band = SoundLevel(value: 0.4, isMuted: true)
        settings.click = SoundLevel(value: 0)

        let audible: SoundSettings = settings.audible

        #expect(audible.band.heard == 0.4)
        #expect(audible.drums == settings.drums)
        #expect(audible.click.heard > 0)
        #expect(audible.firstBeat == settings.firstBeat)
    }
}
