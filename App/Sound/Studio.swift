import AVFAudio
import AudioEngine
import Observation
import PracticeCore

/// Everything that makes sound: the engine, the way to the device, and the settings for both.
@Observable
final class Studio {
    /// The connections that send their sound through the air.
    private static let wirelessPorts: Set<AVAudioSession.Port> = [
        .airPlay, .bluetoothA2DP, .bluetoothHFP, .bluetoothLE
    ]

    /// The time after which a running device has long taken a new song and faded out the one before.
    private static let changeDuration: Duration = .seconds(1)

    /// The device that the system plays on.
    static var currentDevice: OutputDevice? {
        AVAudioSession.sharedInstance().currentRoute.outputs.first.map { port in
            OutputDevice(
                identifier: port.uid,
                name: port.portName,
                isWireless: wirelessPorts.contains(port.portType),
                isSpeaker: port.portType == .builtInSpeaker
            )
        }
    }

    /// The device that the drummer listens with, or nothing if the system names none.
    private(set) var device: OutputDevice?

    /// Tells whether the drums of the open song have a recording of their own, so that they can have a loudness.
    var hasDrums: Bool = false

    /// The song that the engine loaded last, which takes longer to change than the one on the screen.
    ///
    /// The first one is that of the app, because the click of a measurement needs a song before any other is ready.
    @ObservationIgnored private var loadedSong: PracticeCore.Song = .init(
        file: DemoSong.score,
        placement: .unmeasured,
        audioDuration: nil,
        edits: .unchanged
    )
    /// Makes the sound and keeps the only clock.
    @ObservationIgnored private let engine: Engine
    /// Sends the sound to the device.
    @ObservationIgnored private var output: SoundOutput
    /// The attempt to start the device, or nothing before the first one.
    @ObservationIgnored private var waking: Task<Void, Never>?
    /// The player of the open song, or nothing if none is open.
    @ObservationIgnored private var player: EnginePlayer?
    /// How loud everything is and what the click sounds like.
    @ObservationIgnored private(set) var settings: SoundSettings
    /// How much louder the recordings of the open song play, in decibels.
    @ObservationIgnored private var songGain: Double = 0
    /// How much later than the system knows the sound arrives, in seconds.
    @ObservationIgnored var extraDelay: TimeInterval = 0
    /// Takes an error that happens while playing.
    @ObservationIgnored var report: (any Error) -> Void = { _ in
        // Set by the model of the app.
    }

    /// Hears that a song starts to play.
    @ObservationIgnored var songStarts: () -> Void = {
        // Set by the model of the app.
    }

    /// How long the sound needs to the ear of the drummer, in seconds.
    var delay: TimeInterval { output.latency + extraDelay }

    /// The song that the engine holds now.
    private var heldSong: PracticeCore.Song { player?.replacement ?? loadedSong }

    /// Connects an engine with the device.
    init(engine: Engine, settings: SoundSettings) throws {
        self.engine = engine
        self.settings = settings
        output = try SoundOutput(renderer: engine.renderer)
        device = Self.currentDevice
        let click: ClickGrid = loadedSong.clickGrid(announcing: PracticeSettings.standard.announcement)
        try engine.load(EngineTranslation.song(loadedSong, click: click), recordings: .silence)
        output.settle(length: EnginePlayer.songLength)
        apply(settings)
    }

    /// Creates an engine away from the main thread, because it first reserves the memory for all of its sound.
    @concurrent
    nonisolated static func makeEngine() async throws -> Engine {
        try Engine(sampleRate: Recording.sampleRate)
    }

    /// Hands a song to the engine away from the main thread, because the engine copies the recordings.
    @concurrent
    nonisolated private static func load(
        _ song: AudioEngine.Song,
        recordings: SongRecordings,
        into engine: Engine
    ) async throws {
        try engine.load(song, recordings: recordings)
    }

    /// Takes another song.
    ///
    /// - Parameters:
    ///   - session: The state of practicing the song.
    ///   - recordings: The samples of the band and of the drums.
    /// - Returns: The player of the song.
    /// - Throws: The error of an engine that cannot take the song.
    func open(_ session: PracticeSession, recordings: SongRecordings) async throws -> EnginePlayer {
        let click: ClickGrid = session.song.clickGrid(announcing: session.settings.announcement)
        let song: AudioEngine.Song = EngineTranslation.song(session.song, click: click)
        try await Self.load(song, recordings: recordings, into: engine)
        loadedSong = session.song
        // The commands below release what the engine gives back here.
        output.settle(length: EnginePlayer.songLength)
        setGain(session.gainDecibels)
        let next: EnginePlayer = .init(
            engine: engine,
            wakeOutput: { [weak self] in self?.expectSong() },
            delay: { [weak self] in self?.delay ?? 0 },
            changeGain: { [weak self] gain in self?.setGain(gain) },
            settle: { [weak self] length in self?.output.settle(length: length) },
            report: { [weak self] error in self?.report(error) }
        )
        next.setClick(click)
        next.setOffbeats(settings.between)
        player = next
        output.settle(length: EnginePlayer.songLength)
        releaseFormerSong()
        return next
    }

    /// Lets the engine release the recordings of the song before as soon as a running device no longer plays them.
    ///
    /// The engine does so with the next command, which can be far away if the drummer only looks at the new song.
    private func releaseFormerSong() {
        Task { [weak self] in
            try? await Task.sleep(for: Self.changeDuration)
            // The same sound again changes nothing that the drummer hears.
            if let self {
                try? engine.setClickSound(settings.firstBeat.sound, for: .first)
            }
        }
    }

    /// Changes how much louder the recordings of the open song play, in decibels.
    private func setGain(_ gain: Double) {
        songGain = gain
        do {
            try engine.setLevels(settings.levels(songGain: songGain))
        } catch {
            report(error)
        }
        output.settle(length: EnginePlayer.settingLength)
    }

    /// Changes how loud everything is and what the click sounds like.
    func apply(_ settings: SoundSettings) {
        self.settings = settings
        player?.setOffbeats(settings.between)
        do {
            try engine.setLevels(settings.levels(songGain: songGain))
            try engine.setClickSound(settings.firstBeat.sound, for: .first)
            try engine.setClickSound(settings.otherBeats.sound, for: .other)
        } catch {
            report(error)
        }
        output.settle(length: EnginePlayer.settingLength)
    }

    /// Lets the drummer hear a click once.
    func tryClick(isFirstBeat: Bool) {
        wake()
        do {
            try engine.tryClick(isFirstBeat ? .first : .other)
        } catch {
            report(error)
        }
    }

    /// Returns a steady click that takes the place of an open song.
    func makeMetronome() -> EngineMetronome {
        let beat: Int = PracticeCore.Position.ticksPerQuarter
        return EngineMetronome(
            engine: engine,
            ticksPerBeat: beat,
            songDuration: { [weak self] beatCount in
                self?.heldSong.tempoMap.seconds(at: PracticeCore.Position(ticks: beatCount * beat)) ?? 0
            },
            latency: { [weak self] in self?.output.latency ?? 0 },
            prepare: { [weak self] isStarting in try self?.prepareMetronome(isStarting: isStarting) }
        )
    }

    /// Makes room for the steady click, or brings back the sound of the song.
    private func prepareMetronome(isStarting: Bool) throws {
        guard isStarting else {
            player?.restoreClick()
            try engine.setLevels(settings.levels(songGain: songGain))
            return
        }
        let common: TimeSignature = .standard
        let quarters: Meter = .init(tick: 0, numerator: common.beats, denominator: common.noteValue)
        wake()
        try engine.setLevels(settings.measurementLevels)
        try engine.setClickTrack(ClickTrack(meters: [quarters]))
    }

    /// Takes the device that the drummer listens with now, or nothing if the system names none.
    func updateDevice(to new: OutputDevice?) {
        device = new
    }

    /// Makes sure that the device takes the sound, also after a change of devices has interrupted it.
    ///
    /// The engine waits for the device, so nothing that it should play gets lost.
    func wake() {
        guard !output.isRunning else {
            return
        }
        // Only the last attempt can be given up later, so no other one may be left.
        waking?.cancel()
        let starting: SoundOutput = output
        waking = Task { [weak self] in
            do {
                try await starting.start()
            } catch is CancellationError {
                // The app needs no sound any more, or a newer attempt gets it.
            } catch {
                self?.report(error)
            }
        }
    }

    /// Makes room for a song that starts now or as soon as its sound is ready.
    func expectSong() {
        songStarts()
        wake()
    }

    /// Connects with the device again after the system lost all sound.
    func reconnect() {
        do {
            output = try SoundOutput(renderer: engine.renderer)
        } catch {
            report(error)
        }
        updateDevice(to: Self.currentDevice)
    }

    /// Lets other apps play while this one is silent.
    func rest() {
        waking?.cancel()
        output.stop()
    }
}
