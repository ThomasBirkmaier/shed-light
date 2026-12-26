import AudioEngine
import PracticeCore

/// Says what the practice logic knows about a song in the terms of the engine.
enum EngineTranslation {
    /// Translates a song.
    ///
    /// - Parameters:
    ///   - song: The song.
    ///   - click: What the click counts.
    ///   - offset: The second of the recordings at which the song starts.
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
            strokeTicks: song.notes.map(\.position.ticks),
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
}
