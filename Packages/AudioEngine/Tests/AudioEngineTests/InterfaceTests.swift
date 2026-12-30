import AudioEngine
import Testing

/// Checks that the audio core gets everything that the app says, and the app everything that the core tells.
struct InterfaceTests {
    private struct Sound {
        var left: [Float]
        var right: [Float]
    }

    private static let framesPerSecond: Int = 48_000
    private static let framesPerHalfBeat: Int = 12_000

    /// Eight bars at 120 beats per minute.
    private static let song = Song(
        ticksPerQuarter: 480,
        endTick: 480 * 32,
        tempoChanges: [TempoChange(tick: 0, microsecondsPerQuarter: 500_000)],
        click: ClickTrack(meters: [Meter(tick: 0, numerator: 4, denominator: 4)]),
        strokeTicks: []
    )

    /// Loads a song into a new engine.
    private static func engine(
        with song: Song = song,
        left: [Float] = [],
        right: [Float] = []
    ) throws -> Engine {
        let engine = try Engine(sampleRate: Double(framesPerSecond))
        try left.withUnsafeBufferPointer { left in
            try right.withUnsafeBufferPointer { right in
                unsafe try engine.load(song, bandLeft: left, bandRight: right)
            }
        }
        return engine
    }

    private static func render(_ engine: Engine, seconds: Double) -> Sound {
        let count = Int(seconds * Double(framesPerSecond))
        var sound = Sound(left: .init(repeating: 0, count: count), right: .init(repeating: 0, count: count))
        sound.left.withUnsafeMutableBufferPointer { left in
            sound.right.withUnsafeMutableBufferPointer { right in
                guard let leftStart = left.baseAddress, let rightStart = right.baseAddress else {
                    return
                }
                unsafe engine.renderer.render(
                    left: leftStart,
                    right: rightStart,
                    frameCount: UInt32(count),
                    hostTime: 0
                )
            }
        }
        return sound
    }

    /// Lets only one kind of click sound in the first two bars and returns the half beats on which it does.
    private static func halfBeats(
        of kind: ClickSound.Kind,
        in click: ClickTrack,
        rate: Double = 1,
        change: ClickTrack? = nil
    ) throws -> [Int] {
        var song = song
        song.click = click
        let engine = try engine(with: song)
        for other in ClickSound.Kind.allCases {
            let sound = ClickSound(timbre: .beep, pitchHertz: 1_000, level: other == kind ? 1 : 0)
            try engine.setClickSound(sound, for: other)
        }
        if let change {
            try engine.setClickTrack(change)
        }
        try engine.play(Round(identifier: 1, ranges: [0..<3_840], rate: rate), from: 0)
        let samples = render(engine, seconds: 4).left
        return (0..<16).filter { index in
            samples.dropFirst(index * framesPerHalfBeat).prefix(2_400).contains { abs($0) > 0.05 }
        }
    }

    @Test("[SR-e4e622/AK-cmb9] A position tells the place in a round of several ranges, and its end")
    func positionFollowsRound() throws {
        var song = Self.song
        song.tempoChanges.append(TempoChange(tick: 1_920, microsecondsPerQuarter: 1_000_000))
        let engine = try Self.engine(with: song)
        try engine.play(Round(identifier: 3, ranges: [0..<960, 1_920..<3_840], rate: 0.5), from: 480)

        _ = Self.render(engine, seconds: 1)
        _ = Self.render(engine, seconds: 1)
        // One beat at half the tempo lasts a second. The rest of the time is a quarter of a slow beat.
        let first = engine.position(atFrame: 96_000)
        #expect(engine.clock.frame == 48_000)
        #expect(first.state == .playing)
        // The fades before the round take 16 ms.
        #expect(abs(first.tick - 2_160) < 12)
        #expect(abs(first.seconds - 2.5) < 0.025)

        try engine.setRate(0.75)
        _ = Self.render(engine, seconds: 1)
        #expect(abs(engine.position(atFrame: 144_000).tick - 2_520) < 12)

        _ = Self.render(engine, seconds: 4)
        #expect(engine.position(atFrame: 336_000).state == .ended)
        #expect(Self.render(engine, seconds: 1).left.allSatisfy { $0 == 0 })
    }

    @Test("[SR-e4e622/AK-xw02] A round gives way to the next one, unless the app takes that back, and stops")
    func nextRound() throws {
        let engine = try Self.engine()
        try engine.play(Round(identifier: 1, ranges: [0..<960], repeats: true), from: 0)
        try engine.setNextRound(Round(identifier: 2, ranges: [0..<960], repeats: true))
        _ = Self.render(engine, seconds: 1.5)
        #expect(engine.position(atFrame: 72_000).roundIdentifier == 2)

        try engine.setNextRound(Round(identifier: 3, ranges: [0..<960]))
        try engine.setNextRound(nil)
        _ = Self.render(engine, seconds: 1)
        #expect(engine.position(atFrame: 120_000).roundIdentifier == 2)

        try engine.stop()
        _ = Self.render(engine, seconds: 0.5)
        #expect(engine.position(atFrame: 144_000).state == .stopped)
    }

    @Test("[SR-2bbd01/AK-s85j] The click counts each meter and marks the cues")
    func clickTrack() throws {
        let click = ClickTrack(
            meters: [
                Meter(tick: 0, numerator: 4, denominator: 4), Meter(tick: 1_920, numerator: 3, denominator: 4)
            ],
            cues: [960..<1_920]
        )
        #expect(try Self.halfBeats(of: .first, in: click) == [0, 4, 6, 8, 14])
        #expect(try Self.halfBeats(of: .other, in: click) == [2, 10, 12])
        #expect(try Self.halfBeats(of: .first, in: click, change: Self.song.click) == [0, 8])
    }

    @Test("[SR-e14ee0/AK-zgxc] [SR-e14ee0/AK-ycz1] [SR-e14ee0/AK-s0tn] The click divides the beats")
    func clicksBetweenBeats() throws {
        var click = Self.song.click
        #expect(try Self.halfBeats(of: .between, in: click).isEmpty)

        click.between = .always
        #expect(try Self.halfBeats(of: .between, in: click) == [1, 3, 5, 7, 9, 11, 13, 15])
        click.between = .whenSlow
        #expect(try Self.halfBeats(of: .between, in: click).isEmpty)
        #expect(try Self.halfBeats(of: .between, in: click, rate: 0.5) == [2, 6, 10, 14])
    }

    @Test("[SR-08be2b/AK-nc71] Each character of a click has a sound of its own, also for a try")
    func timbres() throws {
        let sounds = try ClickSound.Timbre.allCases.map { timbre in
            let engine = try Engine(sampleRate: Double(Self.framesPerSecond))
            try engine.setClickSound(ClickSound(timbre: timbre, pitchHertz: 1_000, level: 1), for: .first)
            try engine.tryClick(.first)
            return Self.render(engine, seconds: 0.1).left
        }

        #expect(sounds.allSatisfy { sound in sound.contains { abs($0) > 0.05 } })
        #expect(Set(sounds).count == ClickSound.Timbre.allCases.count)
    }

    @Test(
        "Each side of a recording sounds on its side, at the place that the app names",
        arguments: [nil, 0.25]
    )
    func placeOfRecording(change: Double?) throws {
        // The left side sounds after 1 s, the right one after 1.5 s.
        let silence = [Float](repeating: 0, count: Self.framesPerSecond)
        let tone = [Float](repeating: 0.5, count: Self.framesPerSecond)
        var song = Self.song
        song.bandOffsetSeconds = 0.5
        let engine = try Self.engine(
            with: song,
            left: silence + tone,
            right: silence + silence.prefix(24_000) + tone.prefix(24_000)
        )
        try engine.setLevels(Levels(band: 1, drums: 0, click: 0))
        if let change {
            try engine.setBandOffset(seconds: change)
        }
        try engine.play(Round(identifier: 1, ranges: [0..<1_920]), from: 0)
        let sound = Self.render(engine, seconds: 2)
        let left = try #require(sound.left.firstIndex { $0 > 0.25 })
        let right = try #require(sound.right.firstIndex { $0 > 0.25 })

        // The fades before the round and the look ahead of the limiter take less than 1000 frames.
        let place = Int((1 - (change ?? 0.5)) * Double(Self.framesPerSecond))
        #expect((place..<place + 1_000).contains(left))
        #expect(right - left == 24_000)
    }

    @Test("The two sides of a recording have to be equally long")
    func unequalSides() {
        #expect(throws: EngineError.invalidArgument) { try Self.engine(left: [0, 0, 0], right: [0, 0]) }
    }

    @Test("[SR-22bfef/AK-py8v] A round has to end with the song at the latest")
    func roundWithinSong() throws {
        let engine = try Self.engine()

        try engine.play(Round(identifier: 1, ranges: [0..<Self.song.endTick]), from: 0)
        #expect(throws: EngineError.invalidArgument) {
            try engine.play(Round(identifier: 2, ranges: [0..<Self.song.endTick + 1]), from: 0)
        }
    }

    @Test("[SR-22bfef/AK-r8cq] A request that finds no room is told as busy until the next block")
    func busy() throws {
        let engine = try Self.engine()
        _ = Self.render(engine, seconds: 0.01)
        for _ in 0..<256 {
            try engine.tryClick(.first)
        }

        #expect(throws: EngineError.busy) { try engine.tryClick(.first) }
        _ = Self.render(engine, seconds: 0.01)
        #expect(throws: Never.self) { try engine.tryClick(.first) }
    }

    @Test("A song that is half as loud gets 6 dB more")
    func gainFollowsLoudness() throws {
        let gains = try [Float(0.02), 0.04].map { level in
            let samples = (0..<96_000).map { frame in frame % 48 < 24 ? level : -level }
            return try samples.withUnsafeBufferPointer { samples in
                unsafe try SongLoudness.suggestedGain(
                    sampleRate: 48_000,
                    bandLeft: samples,
                    bandRight: samples
                )
            }
        }

        #expect(abs(gains[0] - gains[1] - 6.02) < 0.05)
    }

    @Test("The strokes of the notes reach the core")
    func strokes() throws {
        // A steady noise in which each beat gets a little louder.
        var generator: UInt32 = 1
        let band = (0..<4 * Self.framesPerSecond).map { frame -> Float in
            generator = generator &* 1_664_525 &+ 1_013_904_223
            let noise = Float(generator >> 8) / Float(1 << 23) - 1
            let fade = max(0, 1 - Float(frame % 24_000) / 2_400)
            return 0.1 * noise + 0.15 * fade * (frame % 16 < 8 ? 1 : -1)
        }
        let sounds = try [[], (1..<8).map { $0 * 480 }].map { ticks in
            var song = Self.song
            song.strokeTicks = ticks
            let engine = try Self.engine(with: song, left: band, right: band)
            try engine.setLevels(Levels(band: 1, drums: 0, click: 0))
            try engine.play(Round(identifier: 1, ranges: [0..<3_360], rate: 0.5), from: 0)
            return Self.render(engine, seconds: 6).left
        }

        #expect(sounds[0] != sounds[1])
    }
}
