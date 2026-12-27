internal import AudioCore

extension Engine {
    static func check(_ status: sl_status) throws(EngineError) {
        switch status {
        case SL_STATUS_OK:
            return

        case SL_STATUS_OUT_OF_MEMORY:
            throw .outOfMemory

        case SL_STATUS_BUSY:
            throw .busy

        case SL_STATUS_NO_SONG:
            throw .noSong

        default:
            throw .invalidArgument
        }
    }

    static func int32(_ value: Int) throws(EngineError) -> Int32 {
        guard let result = Int32(exactly: value) else {
            throw .invalidArgument
        }
        return result
    }

    /// Both sides of a recording for the C interface; they hold as long as the buffers do.
    static func recording(
        left: UnsafeBufferPointer<Float>,
        right: UnsafeBufferPointer<Float>
    ) throws(EngineError) -> sl_recording {
        guard left.count == right.count else {
            throw .invalidArgument
        }
        return unsafe sl_recording(left: left.baseAddress, right: right.baseAddress, frame_count: left.count)
    }

    static func convert(_ ranges: [Range<Int>]) -> [sl_tick_range] {
        ranges.map { sl_tick_range(start: Int64($0.lowerBound), end: Int64($0.upperBound)) }
    }

    static func withClickTrack(
        _ click: ClickTrack,
        _ body: (sl_click_track) -> sl_status
    ) throws(EngineError) -> sl_status {
        let meters = try click.meters.map { meter throws(EngineError) in
            sl_meter(
                tick: Int64(meter.tick),
                numerator: try int32(meter.numerator),
                denominator: try int32(meter.denominator)
            )
        }
        return meters.withUnsafeBufferPointer { meterList in
            convert(click.cues).withUnsafeBufferPointer { cueList in
                unsafe body(
                    sl_click_track(
                        meters: meterList.baseAddress,
                        meter_count: meterList.count,
                        cues: cueList.baseAddress,
                        cue_count: cueList.count,
                        between: click.between.value
                    )
                )
            }
        }
    }

    static func withSong(
        _ song: Song,
        band: sl_recording,
        drums: sl_recording,
        _ body: (UnsafePointer<sl_song>) -> sl_status
    ) throws(EngineError) -> sl_status {
        let tempoChanges = try song.tempoChanges.map { change throws(EngineError) in
            sl_tempo_change(
                tick: Int64(change.tick),
                microseconds_per_quarter: try int32(change.microsecondsPerQuarter)
            )
        }
        let ticksPerQuarter = try int32(song.ticksPerQuarter)
        let strokeTicks = song.strokeTicks.map(Int64.init)
        return try unsafe withClickTrack(song.click) { click in
            tempoChanges.withUnsafeBufferPointer { tempoChanges in
                strokeTicks.withUnsafeBufferPointer { strokeTicks in
                    var view = unsafe sl_song(
                        ticks_per_quarter: ticksPerQuarter,
                        end_tick: Int64(song.endTick),
                        tempo_changes: tempoChanges.baseAddress,
                        tempo_change_count: tempoChanges.count,
                        click: click,
                        stroke_ticks: strokeTicks.baseAddress,
                        stroke_tick_count: strokeTicks.count,
                        band: band,
                        drums: drums,
                        band_offset_seconds: song.bandOffsetSeconds
                    )
                    return unsafe body(&view)
                }
            }
        }
    }

    static func withRound(
        _ round: Round,
        _ body: (UnsafePointer<sl_round>) -> sl_status
    ) throws(EngineError) -> sl_status {
        guard let countInBeats = UInt32(exactly: round.countInBeats) else {
            throw .invalidArgument
        }
        return convert(round.ranges).withUnsafeBufferPointer { ranges in
            var view = unsafe sl_round(
                identifier: round.identifier,
                ranges: ranges.baseAddress,
                range_count: ranges.count,
                rate: round.rate,
                count_in_beats: countInBeats,
                repeats: round.repeats
            )
            return unsafe body(&view)
        }
    }

    static func state(of position: sl_position) -> Position.State {
        switch position.state {
        case SL_STATE_COUNT_IN:
            .countIn(beat: Int(position.count_in_beat), count: Int(position.count_in_beats))

        case SL_STATE_PLAYING:
            .playing

        case SL_STATE_ENDED:
            .ended

        default:
            .stopped
        }
    }
}
