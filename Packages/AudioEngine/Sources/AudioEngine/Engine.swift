internal import AudioCore

/// Plays rounds of a song: the band recording, drums made from hits, and a click, all from
/// one clock.
///
/// Every function but `load` returns at once. All may be called from any thread but the audio
/// callback, which only uses `renderer`.
@safe
public final class Engine: @unchecked Sendable {
    // The C interface guards the engine against calls from several threads.
    private let core: OpaquePointer

    /// For the audio callback.
    public var renderer: Renderer {
        unsafe Renderer(core: core)
    }

    /// The newest block of the audio callback.
    public var clock: Clock {
        let newest = unsafe sl_engine_clock(core)
        return Clock(frame: newest.frame, hostTime: newest.host_time)
    }

    /// Creates an engine for a sample rate of 8000 to 192 000 Hz.
    ///
    /// It makes the sounds of the drum kit, which takes a moment.
    public init(sampleRate: Double) throws(EngineError) {
        var created: OpaquePointer?
        try Self.check(unsafe sl_engine_create(sampleRate, &created))
        guard let result = unsafe created else {
            throw .outOfMemory
        }
        unsafe core = result
    }

    /// Stops and takes another song.
    ///
    /// The recording has the sample rate of the engine; a mono recording gives the same samples for
    /// both sides, a song without a recording gives none. The engine copies them and searches them
    /// for strokes, which takes about a second for a song of some minutes, so call it away from the
    /// main thread. Until then, the old song plays on. If calls overlap, the song of the call that
    /// began last stays. A sample that is no number or lies beyond 16 times full scale comes from a
    /// damaged file and is silent.
    public func load(
        _ song: Song,
        bandLeft: UnsafeBufferPointer<Float>,
        bandRight: UnsafeBufferPointer<Float>
    ) throws(EngineError) {
        guard bandLeft.count == bandRight.count else {
            throw .invalidArgument
        }
        let tempoChanges = try song.tempoChanges.map { change throws(EngineError) in
            sl_tempo_change(
                tick: Int64(change.tick),
                microseconds_per_quarter: try Self.int32(change.microsecondsPerQuarter)
            )
        }
        let ticksPerQuarter = try Self.int32(song.ticksPerQuarter)
        let hits = try Self.convert(song.drumHits)
        let status = try unsafe Self.withClickTrack(song.click) { click in
            tempoChanges.withUnsafeBufferPointer { tempoChanges in
                hits.withUnsafeBufferPointer { hits in
                    var view = unsafe sl_song(
                        ticks_per_quarter: ticksPerQuarter,
                        end_tick: Int64(song.endTick),
                        tempo_changes: tempoChanges.baseAddress,
                        tempo_change_count: tempoChanges.count,
                        click: click,
                        drum_hits: hits.baseAddress,
                        drum_hit_count: hits.count,
                        band_left: bandLeft.baseAddress,
                        band_right: bandRight.baseAddress,
                        band_frame_count: bandLeft.count,
                        band_offset_seconds: song.bandOffsetSeconds
                    )
                    return unsafe sl_engine_load_song(core, &view)
                }
            }
        }
        try Self.check(status)
    }

    /// Takes another drum part for the song, also while it plays.
    ///
    /// The strokes that were found in the recording stay. If they were found with a wrong drum
    /// part, load the song again.
    public func setDrumHits(_ hits: [DrumHit]) throws(EngineError) {
        try Self.check(
            try Self.convert(hits).withUnsafeBufferPointer { list in
                unsafe sl_engine_set_drum_hits(core, list.baseAddress, list.count)
            }
        )
    }

    /// Moves the recording against the song, also while it plays.
    ///
    /// Tick 0 then sounds together with this second of the recording, as with
    /// `Song.bandOffsetSeconds`. That holds until the call for another offset or another song.
    /// Clicks, drums and position stay. A round that plays moves over with a short crossfade, so
    /// about ten calls a second are enough for a slider.
    public func setBandOffset(seconds: Double) throws(EngineError) {
        try Self.check(unsafe sl_engine_set_band_offset(core, seconds))
    }

    /// Takes another click for the song, also while it plays.
    public func setClickTrack(_ click: ClickTrack) throws(EngineError) {
        try Self.check(
            unsafe Self.withClickTrack(click) { track in
                var view = unsafe track
                return unsafe sl_engine_set_click_track(core, &view)
            }
        )
    }

    /// Starts a round now and drops the next round.
    ///
    /// The tick lies in a range of the round; a repeat starts at the first range again.
    public func play(_ round: Round, from startTick: Int) throws(EngineError) {
        try Self.check(
            unsafe Self.withRound(round) { view in
                unsafe sl_engine_play(core, view, Int64(startTick))
            }
        )
    }

    /// Sets the round that follows the one that plays, or none.
    ///
    /// In the last 0.02 s of a round, the call counts for the end of the round after it. While
    /// nothing plays, it has no effect.
    public func setNextRound(_ round: Round?) throws(EngineError) {
        guard let round else {
            try Self.check(unsafe sl_engine_set_next_round(core, nil))
            return
        }
        try Self.check(
            unsafe Self.withRound(round) { view in
                unsafe sl_engine_set_next_round(core, view)
            }
        )
    }

    /// Fades out and stops.
    public func stop() throws(EngineError) {
        try Self.check(unsafe sl_engine_stop(core))
    }

    /// Changes the rate of the round that plays, now and for its repeats, 0.25 to 1.5.
    ///
    /// The pitch of the recording stays. While nothing plays, the call has no effect.
    public func setRate(_ rate: Double) throws(EngineError) {
        try Self.check(unsafe sl_engine_set_rate(core, rate))
    }

    /// Turns the drum part on or off for the round that plays, now and for its repeats.
    ///
    /// While nothing plays, it has no effect.
    public func setPlaysDrums(_ playsDrums: Bool) throws(EngineError) {
        try Self.check(unsafe sl_engine_set_plays_drums(core, playsDrums))
    }

    /// Sets the levels of the parts.
    public func setLevels(_ levels: Levels) throws(EngineError) {
        let view = sl_levels(band: levels.band, drums: levels.drums, click: levels.click)
        try Self.check(unsafe sl_engine_set_levels(core, view))
    }

    /// Sets how a kind of click sounds.
    public func setClickSound(
        _ sound: ClickSound,
        for kind: ClickSound.Kind
    ) throws(EngineError) {
        let view = sl_click_sound(
            timbre: sound.timbre.value,
            pitch_hertz: sound.pitchHertz,
            level: sound.level
        )
        try Self.check(unsafe sl_engine_set_click_sound(core, kind.value, view))
    }

    /// Plays one click now, to try its sound.
    public func tryClick(_ kind: ClickSound.Kind) throws(EngineError) {
        try Self.check(unsafe sl_engine_try_click(core, kind.value))
    }

    /// What sounds at an output frame.
    ///
    /// The answer holds for frames up to two seconds before the clock, so a display can subtract
    /// the delay of its output.
    public func position(atFrame frame: Double) -> Position {
        let position = unsafe sl_engine_position(core, frame)
        return Position(
            state: Self.state(of: position),
            tick: position.tick,
            seconds: position.seconds,
            rate: position.rate,
            roundIdentifier: position.round_identifier,
            roundCount: position.round_count,
            rangeIndex: Int(position.range_index)
        )
    }

    deinit {
        unsafe sl_engine_destroy(core)
    }
}
