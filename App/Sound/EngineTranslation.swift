import AudioEngine
import PracticeCore

/// Says what the practice logic knows about a song in the terms of the engine.
enum EngineTranslation {
    /// The sound of each instrument.
    private static let drums: [DrumInstrument: AudioEngine.Drum] = [
        .china: .china,
        .clap: .clap,
        .crashLeft: .crashLeft,
        .crashRight: .crashRight,
        .floorTom: .floorTom,
        .hiHatClosed: .hatClosed,
        .hiHatOpen: .hatOpen,
        .hiHatPedal: .hatPedal,
        .kick: .kick,
        .other: .other,
        .ride: .ride,
        .rideBell: .rideBell,
        .sideStick: .sideStick,
        .snare: .snare,
        .splash: .splash,
        .tom1: .tom1,
        .tom2: .tom2,
        .tom3: .tom3
    ]

    /// Translates a song.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - click: What the click counts.
    ///   - offset: The second of the recording at which the song starts.
    /// - Returns: The song in the terms of the engine.
    static func song(_ song: PracticeCore.Song, click: ClickGrid, offset: Double) -> AudioEngine.Song {
        AudioEngine.Song(
            ticksPerQuarter: PracticeCore.Position.ticksPerQuarter,
            endTick: song.end.ticks,
            tempoChanges: song.tempoMap.changes.map { change in
                AudioEngine.TempoChange(
                    tick: change.position.ticks,
                    microsecondsPerQuarter: change.microsecondsPerQuarter
                )
            },
            click: track(click, between: .off),
            // No round plays the strokes, but they tell the engine where a slowed-down recording has to stay sharp.
            drumHits: hits(song.notes),
            bandOffsetSeconds: offset
        )
    }

    /// Translates what the click counts.
    static func track(_ click: ClickGrid, between: ClickTrack.Between) -> ClickTrack {
        ClickTrack(
            meters: click.meterChanges.map { change in
                Meter(
                    tick: change.position.ticks,
                    numerator: change.timeSignature.beats,
                    denominator: change.timeSignature.noteValue
                )
            },
            cues: click.announcements.map { range in range.lowerBound.ticks..<range.upperBound.ticks },
            between: between
        )
    }

    /// Translates strokes.
    private static func hits(_ notes: [DrumNote]) -> [DrumHit] {
        notes.map { note in
            DrumHit(
                tick: note.position.ticks,
                drum: drums[note.instrument] ?? .other,
                velocity: Int(note.velocity)
            )
        }
    }
}
