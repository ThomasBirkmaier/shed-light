extension PracticeSession {
    /// The ratio of the tempo to the original one; it is exactly 1 at the original tempo.
    public var tempoRatio: Double { record.tempoRatio }

    /// The tempo in quarter notes per minute at the place whose tempo counts for the drummer.
    ///
    /// That is the start of the fill, the section or the marked bars that repeat, and in the whole song the place that
    /// the player reached last.
    public var beatsPerMinute: Int { Int((exactOriginal * tempoRatio).rounded()) }

    /// The original tempo in quarter notes per minute at the same place.
    public var originalBeatsPerMinute: Int { Int(exactOriginal.rounded()) }

    /// The slowest and the fastest tempo in quarter notes per minute at the same place.
    public var supportedBeatsPerMinute: ClosedRange<Int> {
        let slowest: Double = exactOriginal * Tempo.supportedRatios.lowerBound
        let fastest: Double = exactOriginal * Tempo.supportedRatios.upperBound
        return Int(slowest.rounded())...Int(fastest.rounded())
    }

    /// The tempos in quarter notes per minute at which the steps stop at the same place, from slow to fast.
    ///
    /// They are the original tempo and the multiples of 5 that are not right next to it.
    public var tempoStops: [Int] {
        let original: Int = originalBeatsPerMinute
        return supportedBeatsPerMinute.filter { tempo in
            tempo == original
                || (tempo.isMultiple(of: Tempo.step) && abs(tempo - original) > Tempo.nearestStop)
        }
    }

    /// The original tempo at the place whose tempo counts, as exactly as the MIDI file has it.
    private var exactOriginal: Double { song.tempoMap.beatsPerMinute(at: tempoPlace) }

    /// The place whose tempo counts for the drummer.
    private var tempoPlace: Position {
        switch (stage, spot) {
        case (.song, _):
            position

        case (.fill, let spot?):
            spot.range.lowerBound

        case (.bars, _), (.fill, nil), (.section, _):
            loop.lowerBound
        }
    }

    /// Changes the tempo of the song so that the place whose tempo counts has the given one.
    mutating func setTempo(_ beatsPerMinute: Int) -> PlaybackEffect {
        let chosen: Int = beatsPerMinute.clamped(to: supportedBeatsPerMinute)
        let isOriginal: Bool = chosen == originalBeatsPerMinute
        return setTempoRatio(isOriginal ? Tempo.original : Double(chosen) / exactOriginal)
    }

    /// Goes this number of stops to a faster tempo, or to a slower one if it is negative.
    mutating func stepTempo(by count: Int) -> PlaybackEffect {
        let current: Int = beatsPerMinute
        let slower: [Int] = tempoStops.filter { stop in stop < current }
        let faster: [Int] = tempoStops.filter { stop in stop > current }
        let steps: Int = count.clamped(to: -slower.count...faster.count)
        guard steps != 0 else {
            return .nothing
        }
        return setTempo(steps < 0 ? slower[slower.count + steps] : faster[steps - 1])
    }

    /// Changes from another tempo to the original one, or back to the last other one.
    ///
    /// If the drummer has chosen no other tempo yet, it is a slower stop.
    mutating func toggleTempo() -> PlaybackEffect {
        guard tempoRatio == Tempo.original else {
            return setTempoRatio(Tempo.original)
        }
        if let other: Double = record.otherTempoRatio {
            return setTempoRatio(other)
        }
        let wanted: Double = exactOriginal * Tempo.firstSlowRatio
        let slower: [Int] = tempoStops.filter { stop in stop < self.originalBeatsPerMinute }
        let nearest: Int? = slower.min { first, second in
            abs(Double(first) - wanted) < abs(Double(second) - wanted)
        }
        return nearest.map { stop in setTempo(stop) } ?? .nothing
    }

    /// Changes the ratio of the tempo as far as the app can play it.
    private mutating func setTempoRatio(_ ratio: Double) -> PlaybackEffect {
        let supported: ClosedRange<Double> = Tempo.supportedRatios
        let chosen: Double = min(max(ratio, supported.lowerBound), supported.upperBound)
        guard chosen != tempoRatio else {
            return .nothing
        }
        record.setTempoRatio(chosen)
        round = Round(
            ranges: round.ranges,
            start: round.start,
            tempoRatio: chosen,
            countInBeats: round.countInBeats
        )
        return isPlaying ? .update : .nothing
    }
}
