import AudioEngine
import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks that the sound says what the screen shows.
@Suite("Sound of a song")
struct EngineSoundTests {
    /// The second of the recording with its only click.
    private static let click: Double = 1
    /// How much later the drummer wants the strokes, in milliseconds.
    private static let shift: Int = 200

    /// The engine.
    private let studio: SilentStudio
    /// The song that comes with the app.
    private let song: PracticeCore.Song = .init(
        file: DemoSong.score,
        placement: .unmeasured,
        audioDuration: nil,
        edits: .unchanged
    )

    /// Prepares the engine.
    init() throws { studio = try SilentStudio(delay: 0) }

    /// Returns after how many seconds a song makes the first sound.
    private func firstSound(of model: PracticeModel) -> TimeInterval {
        // The engine takes the levels with its next samples.
        studio.advance()
        let start: TimeInterval = studio.time
        model.send(.togglePlayback)
        for _: Int in 0..<400 where studio.peak < 0.01 {
            studio.advance()
        }
        return studio.time - start
    }

    @Test(
        "[SR-ce4c4b/AK-wyrz] plays the recording where the drummer put the strokes",
        arguments: [false, true]
    )
    func movesRecording(isOpenedAgain: Bool) async throws {
        let folder: WorkFolder = try .init()
        let file: URL = try folder.write(WAVFile.bytes(clicks: [Self.click], duration: 4), to: "Band.wav")
        let recordings: SongRecordings = .init(band: try await .read(file), drums: .silence)
        try studio.apply(SoundSettings(band: SoundLevel(value: 1), click: SoundLevel(value: 0)))
        var model: PracticeModel = try studio.open(song, recordings: recordings)
        model.send(.moveStrokes(.milliseconds(Self.shift)))
        let offset: Double = model.session.song.placement.audioOffset
        #expect(offset != 0)
        if isOpenedAgain {
            model = try studio.open(model.session.song, recordings: recordings)
        }

        #expect(abs(firstSound(of: model) - (Self.click - offset)) < 0.05)
    }

    @Test("[SR-00f6b0] clicks again after something else has used the click")
    func restoresClick() throws {
        let model: PracticeModel = try studio.open(song)
        try studio.apply(SoundSettings(click: SoundLevel(value: 1)))
        try studio.borrowClick()
        _ = firstSound(of: model)
        // The first click is over, and the next bar is still to come.
        studio.run(for: 0.2, following: model)
        studio.forgetPeak()
        studio.run(for: 1, following: model)

        #expect(studio.peak > 0)
        #expect(try studio.moment().position < song.practiceBars[1].range.lowerBound)
    }

    @Test("[SR-76200e/AK-p9hr] tells the engine how loud the drummer wants the song")
    func changesGain() throws {
        let model: PracticeModel = try studio.open(song)
        model.send(.setGain(decibels: 4))
        #expect(studio.gain == 4)
    }

    @Test("[SR-ce4c4b] plays the bar that comes in at the end when the drummer moves the strokes")
    func playsNewBar() throws {
        let bars: Int = 8
        let file: [UInt8] = MIDIFile.bytes(bars: bars, keys: [])
        let short: PracticeCore.Song = .init(
            file: try MIDIImporter(drumMap: .generalMIDI).score(from: file),
            placement: .unmeasured,
            audioDuration: Double(bars * 4) * MIDIFile.secondsPerBeat,
            edits: .unchanged
        )
        let model: PracticeModel = try studio.open(short)
        model.send(.moveStrokes(.milliseconds(-Self.shift)))
        let new: [PracticeBar] = model.session.song.practiceBars
        #expect(new.count == short.practiceBars.count + 1)
        let start: PracticeCore.Position = try #require(new.last).range.lowerBound

        model.send(.goTo(start))
        model.send(.togglePlayback)
        studio.run(for: 0.1, following: model)

        #expect(studio.errors.isEmpty)
        #expect(try studio.moment().phase == .playing)
        #expect(try studio.moment().position > start)
    }

    /// Counts the sounds that start while time passes.
    private func attackCount(within duration: TimeInterval, of model: PracticeModel) -> Int {
        let end: TimeInterval = studio.time + duration
        var count: Int = 0
        var wasLoud: Bool = false
        while studio.time < end {
            studio.forgetPeak()
            studio.advance()
            _ = model.follow(at: studio.time)
            let isLoud: Bool = studio.peak > 0.02
            count += isLoud && !wasLoud ? 1 : 0
            wasLoud = isLoud
        }
        return count
    }

    @Test(
        "[SR-e14ee0/AK-zgxc] clicks between the beats, also after the strokes have moved",
        arguments: [false, true]
    )
    func clicksBetweenBeats(isMoved: Bool) throws {
        let model: PracticeModel = try studio.open(song)
        try studio.apply(SoundSettings(click: SoundLevel(value: 1)))
        model.send(.togglePlayback)
        let count: Int = attackCount(within: 4, of: model)
        model.stop()

        studio.setOffbeats(.always)
        if isMoved {
            model.send(.moveStrokes(.bars(1)))
        }
        model.send(.togglePlayback)

        #expect(count > 4)
        #expect(attackCount(within: 4, of: model) >= 2 * count - 2)
    }

    @Test("counts the beats that the song has, and announces its sections")
    func translatesClick() throws {
        let announced: ClickTrack = EngineTranslation.track(
            song.clickGrid(announcing: .lastBars(1)),
            between: .whenSlow
        )
        #expect(announced.cues.count == song.sections.count - 1)
        #expect(announced.cues.map(\.upperBound) == song.sections.dropFirst().map(\.range.lowerBound.ticks))
        #expect(announced.between == .whenSlow)

        var file: [UInt8] = MIDIFile.bytes(bars: 7, keys: [])
        let four: [UInt8] = [0x58, 4, 4, 2]
        let place: Int = try #require(
            file.indices.first { index in file[index...].starts(with: four) }
        )
        file.replaceSubrange(place..<place + four.count, with: [0x58, 4, 7, 3])
        let odd: PracticeCore.Song = .init(
            file: try MIDIImporter(drumMap: .generalMIDI).score(from: file),
            placement: .unmeasured,
            audioDuration: nil,
            edits: .unchanged
        )
        let track: ClickTrack = EngineTranslation.track(odd.clickGrid(announcing: .silent), between: .off)
        #expect(track.meters.first == Meter(tick: 0, numerator: 7, denominator: 8))
    }

    @Test("wakes the output and tells why the engine plays nothing")
    func reportsError() throws {
        var errorCount: Int = 0
        var wakeCount: Int = 0
        // This engine has no song.
        let player: EnginePlayer = .init(
            engine: try Engine(sampleRate: Recording.sampleRate),
            wakeOutput: { wakeCount += 1 },
            delay: { 0 },
            changeGain: { _ in
                // The test hears nothing.
            },
            settle: { _ in
                // The engine has nothing to take.
            },
            report: { _ in errorCount += 1 }
        )

        player.play(PracticeSession(song: song, record: .new, settings: .standard).round)

        #expect(errorCount == 1)
        #expect(wakeCount == 1)
    }
}
