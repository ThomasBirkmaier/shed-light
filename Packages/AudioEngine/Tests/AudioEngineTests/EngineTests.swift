import AudioEngine
import Testing

struct EngineTests {
    /// Eight bars of 4/4 at 120 beats per minute without a recording.
    private static let song = Song(
        ticksPerQuarter: 480,
        endTick: 480 * 32,
        tempoChanges: [TempoChange(tick: 0, microsecondsPerQuarter: 500_000)],
        click: ClickTrack(meters: [Meter(tick: 0, numerator: 4, denominator: 4)]),
        strokeTicks: [0]
    )

    private static func makeEngine() throws -> Engine {
        let engine = try Engine(sampleRate: 48_000)
        let empty = unsafe UnsafeBufferPointer<Float>(start: nil, count: 0)
        unsafe try engine.load(song, bandLeft: empty, bandRight: empty)
        return engine
    }

    private static func render(_ engine: Engine, frameCount: Int, hostTime: UInt64) -> [Float] {
        var left = [Float](repeating: 0, count: frameCount)
        var right = left
        left.withUnsafeMutableBufferPointer { leftSide in
            right.withUnsafeMutableBufferPointer { rightSide in
                guard let leftStart = leftSide.baseAddress, let rightStart = rightSide.baseAddress else {
                    return
                }
                unsafe engine.renderer.render(
                    left: leftStart,
                    right: rightStart,
                    frameCount: UInt32(frameCount),
                    hostTime: hostTime
                )
            }
        }
        return left
    }

    @Test("A round sounds and its position names it")
    func roundSounds() throws {
        let engine = try Self.makeEngine()
        try engine.play(Round(identifier: 7, ranges: [0..<1_920], repeats: true), from: 0)

        let samples = Self.render(engine, frameCount: 4_096, hostTime: 5)

        #expect(samples.contains { abs($0) > 0.1 })
        let position = engine.position(atFrame: 4_096)
        #expect(position.state == .playing)
        #expect(position.roundIdentifier == 7)
        #expect(engine.clock.hostTime == 5)
    }

    @Test("The drums sound from their own recording at their own level")
    func drumsHaveTheirOwnRecording() throws {
        let engine = try Engine(sampleRate: 48_000)
        let band = [Float](repeating: 0.5, count: 48_000)
        let drums = [Float](repeating: 0.25, count: 48_000)
        try band.withUnsafeBufferPointer { band in
            try drums.withUnsafeBufferPointer { drums in
                unsafe try engine.load(
                    Self.song,
                    bandLeft: band,
                    bandRight: band,
                    drumsLeft: drums,
                    drumsRight: drums
                )
            }
        }
        try engine.setLevels(Levels(band: 0, drums: 1, click: 0))
        try engine.play(Round(identifier: 1, ranges: [0..<1_920]), from: 0)

        let samples = Self.render(engine, frameCount: 4_096, hostTime: 0)

        #expect(samples.last == 0.25)
    }

    @Test("A count-in reports its beats")
    func countInReportsBeats() throws {
        let engine = try Self.makeEngine()
        try engine.play(Round(identifier: 1, ranges: [0..<1_920], countInBeats: 4), from: 0)

        _ = Self.render(engine, frameCount: 4_096, hostTime: 0)

        #expect(engine.position(atFrame: 4_096).state == .countIn(beat: 1, count: 4))
    }

    @Test("A round that changes goes on from where it is")
    func changedRoundGoesOn() throws {
        let engine = try Self.makeEngine()
        try engine.play(Round(identifier: 1, ranges: [0..<960], repeats: true), from: 0)
        _ = Self.render(engine, frameCount: 24_000, hostTime: 0)
        let before = engine.position(atFrame: 24_000)

        try engine.move(to: Round(identifier: 2, ranges: [0..<1_920], repeats: true))
        _ = Self.render(engine, frameCount: 4_096, hostTime: 0)

        let after = engine.position(atFrame: 28_096)
        #expect(after.roundIdentifier == 2)
        #expect(after.roundCount == before.roundCount)
        #expect(after.tick > before.tick)
    }

    @Test("Other notes keep the recording")
    func otherNotesKeepTheRecording() throws {
        let engine = try Engine(sampleRate: 48_000)
        let samples = [Float](repeating: 0.25, count: 96_000)
        try samples.withUnsafeBufferPointer { samples in
            unsafe try engine.load(Self.song, bandLeft: samples, bandRight: samples)
        }
        var other = Self.song
        other.tempoChanges = [TempoChange(tick: 0, microsecondsPerQuarter: 1_000_000)]
        other.bandOffsetSeconds = 0.5

        try engine.replaceSong(other)
        try engine.setLevels(Levels(band: 1, drums: 0, click: 0))
        try engine.play(Round(identifier: 1, ranges: [0..<480]), from: 0)
        let samplesHeard = Self.render(engine, frameCount: 24_000, hostTime: 0)

        #expect(samplesHeard.last == 0.25)
        let position = engine.position(atFrame: 24_000)
        // Half of the first quarter, because it lasts a second now. The fades before it take a while.
        #expect(abs(position.tick - 240) < 24)
    }

    @Test("A song that is too quiet gets a gain that both of its recordings follow")
    func quietSongGetsGain() throws {
        let samples = (0..<96_000).map { frame in frame.isMultiple(of: 48) ? Float(0.01) : -0.01 }
        let empty = unsafe UnsafeBufferPointer<Float>(start: nil, count: 0)
        let engine = try Self.makeEngine()
        let (gain, gainOfDrums) = try samples.withUnsafeBufferPointer { samples in
            unsafe try engine.load(
                Self.song,
                bandLeft: samples,
                bandRight: samples,
                drumsLeft: samples,
                drumsRight: samples
            )
            return (
                unsafe try SongLoudness.suggestedGain(
                    sampleRate: 48_000,
                    bandLeft: samples,
                    bandRight: samples
                ),
                unsafe try SongLoudness.suggestedGain(
                    sampleRate: 48_000,
                    bandLeft: empty,
                    bandRight: empty,
                    drumsLeft: samples,
                    drumsRight: samples
                )
            )
        }
        #expect(gain > 0)
        #expect(gain == gainOfDrums)
        #expect(Levels.songGainRange.contains(gain))

        for (band, drums) in [(1.0, 0.0), (0.0, 1.0)] {
            try engine.setLevels(Levels(band: band, drums: drums, click: 0, songGainDecibels: gain))
            try engine.play(Round(identifier: 1, ranges: [0..<1_920]), from: 0)
            let sound = Self.render(engine, frameCount: 4_096, hostTime: 0)
            #expect(sound.suffix(1_024).contains { abs($0) > 0.02 })
        }
        #expect(throws: EngineError.invalidArgument) { try engine.setLevels(Levels(songGainDecibels: 25)) }
    }

    @Test("An engine lives as long as a device can ask it for sound")
    func outputKeepsEngine() throws {
        var engine: Engine? = try Self.makeEngine()
        weak let kept = engine
        let renderer = try #require(engine?.renderer)

        engine = nil

        withExtendedLifetime(renderer) {
            #expect(kept != nil)
        }
    }

    @Test("Input that the engine cannot use is refused")
    func refusesUnusableInput() throws {
        let engine = try Self.makeEngine()
        let negative = Round(identifier: 1, ranges: [0..<1_920], countInBeats: -1)

        #expect(throws: EngineError.invalidArgument) { try engine.play(negative, from: 0) }
        #expect(throws: EngineError.invalidArgument) { try engine.move(to: negative) }
        #expect(throws: EngineError.invalidArgument) { try engine.setRate(9) }
        #expect(throws: EngineError.invalidArgument) { try engine.setBandOffset(seconds: 100_000) }
        #expect(throws: EngineError.invalidArgument) { try Engine(sampleRate: 1) }
    }

    @Test("A round needs a song")
    func needsSong() throws {
        let engine = try Engine(sampleRate: 48_000)

        #expect(throws: EngineError.noSong) { try engine.replaceSong(Self.song) }
        #expect(throws: EngineError.noSong) {
            try engine.play(Round(identifier: 1, ranges: [0..<1_920]), from: 0)
        }
    }
}
