import AVFAudio
import AudioEngine
import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// An engine whose sound nobody hears, with a clock that a test moves.
final class SilentStudio {
    /// The number of samples that the engine makes at once.
    private static let blockLength: Int = 480

    /// Makes the sound.
    private let engine: Engine
    /// How long the sound needs to the ear, in seconds.
    var delay: TimeInterval
    /// The errors that the players reported.
    private(set) var errors: [any Error] = []
    /// How much louder the recordings play, in decibels.
    private(set) var gain: Double = 0
    /// The time on the clock of the display.
    private(set) var time: TimeInterval = 100
    /// Plays the song that is open, or nothing before the first one.
    private var player: EnginePlayer?
    /// Tells whether a device has asked for sound.
    private var isTaken: Bool = false
    /// The largest sample so far.
    private(set) var peak: Float = 0
    /// The end of the last samples that were not silent.
    private(set) var lastSound: TimeInterval = 0

    /// The song that the player gave the engine in the place of the open one, or nothing if it did not.
    var replacement: PracticeCore.Song? { player?.replacement }

    /// Creates an engine without a song.
    init(delay: TimeInterval) throws {
        engine = try Engine(sampleRate: Recording.sampleRate)
        self.delay = delay
    }

    /// Opens a song without a recording for practicing.
    func open(_ song: PracticeCore.Song) throws -> PracticeModel { try open(song, recordings: .silence) }

    /// Opens a song for practicing.
    func open(_ song: PracticeCore.Song, recordings: SongRecordings) throws -> PracticeModel {
        let session: PracticeSession = .init(song: song, record: .new, settings: .standard)
        let click: ClickGrid = song.clickGrid(announcing: session.settings.announcement)
        try engine.load(EngineTranslation.song(song, click: click), recordings: recordings)
        let next: EnginePlayer = .init(
            engine: engine,
            wakeOutput: {
                // The test asks for the sound itself.
            },
            delay: { [weak self] in self?.delay ?? 0 },
            changeGain: { [weak self] gain in self?.gain = gain },
            settle: { [weak self] length in
                if self?.isTaken == false {
                    self?.render(length)
                }
            },
            report: { [weak self] error in self?.errors.append(error) }
        )
        next.setClick(click)
        player = next
        return PracticeModel(title: "", session: session, player: next) { _ in
            // The tests keep nothing.
        }
    }

    /// Creates a steady click in place of the open song.
    ///
    /// - Parameter song: Tells which song is open.
    /// - Returns: The click.
    func makeMetronome(of song: @escaping () -> PracticeCore.Song) -> EngineMetronome {
        EngineMetronome(
            engine: engine,
            ticksPerBeat: PracticeCore.Position.ticksPerQuarter,
            songDuration: { beatCount in
                song().tempoMap.seconds(at: Position(ticks: beatCount * Position.ticksPerQuarter))
            },
            latency: { [weak self] in self?.delay ?? 0 },
            prepare: { _ in
                // The click may sound like that of the song.
            }
        )
    }

    /// Lets something else use the click, which then counts whole notes, and gives it back to the song.
    func borrowClick() throws {
        try engine.setClickTrack(ClickTrack(meters: [Meter(tick: 0, numerator: 1, denominator: 1)]))
        try #require(player).restoreClick()
    }

    /// Changes when the click also counts between the beats.
    func setOffbeats(_ between: ClickTrack.Between) { player?.setOffbeats(between) }

    /// Forgets the loudest sample so far.
    func forgetPeak() {
        peak = 0
    }

    /// Changes how loud everything is and what the click sounds like.
    func apply(_ settings: SoundSettings) throws {
        player?.setOffbeats(settings.between)
        try engine.setLevels(settings.levels(songGain: gain))
        try engine.setClickSound(settings.firstBeat.sound, for: .first)
        try engine.setClickSound(settings.otherBeats.sound, for: .other)
    }

    /// Returns what the drummer hears now.
    func moment() throws -> Moment {
        try #require(player).moment(at: time)
    }

    /// Lets time pass while the screen follows the song.
    ///
    /// - Parameters:
    ///   - duration: The time in seconds.
    ///   - model: What the screens show.
    func run(for duration: TimeInterval, following model: PracticeModel) {
        let end: TimeInterval = time + duration
        while time < end {
            advance()
            _ = model.follow(at: time)
        }
    }

    /// Lets time pass in which the device asks for no sound, while the screen follows the song.
    ///
    /// - Parameters:
    ///   - duration: The time in seconds.
    ///   - model: What the screens show.
    func pause(for duration: TimeInterval, following model: PracticeModel) {
        time += duration
        _ = model.follow(at: time)
    }

    /// Makes the next samples.
    func advance() {
        isTaken = true
        render(Self.blockLength)
        time += Double(Self.blockLength) / Recording.sampleRate
    }

    /// Lets the engine make a number of samples at the present time.
    private func render(_ length: Int) {
        var left: [Float] = .init(repeating: 0, count: length)
        var right: [Float] = left
        left.withUnsafeMutableBufferPointer { left in
            right.withUnsafeMutableBufferPointer { right in
                guard let first: UnsafeMutablePointer<Float> = left.baseAddress,
                    let second: UnsafeMutablePointer<Float> = right.baseAddress
                else {
                    return
                }
                unsafe engine.renderer.render(
                    left: first,
                    right: second,
                    frameCount: UInt32(length),
                    hostTime: AVAudioTime.hostTime(forSeconds: time)
                )
            }
        }
        let loudest: Float = max(left.max() ?? 0, right.max() ?? 0)
        peak = max(peak, loudest)
        if loudest > 0 {
            lastSound = time + Double(length) / Recording.sampleRate
        }
    }
}
