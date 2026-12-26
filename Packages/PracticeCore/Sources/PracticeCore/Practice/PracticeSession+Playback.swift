extension PracticeSession {
    /// The number of beats with which the app counts in a bar that is too short or too long for it.
    private static let standardCountInBeats: Int = 4

    /// The numbers of beats of a bar with which the app counts it in.
    private static let usualCountInBeats: ClosedRange<Int> = 3...16

    /// Starts the player at the place where it stopped, or stops it.
    mutating func togglePlayback() -> PlaybackEffect {
        let wasPlaying: Bool = isPlaying
        isPlaying = !wasPlaying
        isCountingIn = isPlaying
        let effect: PlaybackEffect = start(at: position)
        return wasPlaying ? .stop : effect
    }

    /// Plays what repeats from its start.
    mutating func startOver() -> PlaybackEffect {
        isPlaying = true
        isCountingIn = true
        return start(at: loopStart)
    }

    /// Follows the player to a place, unless it has stopped since.
    mutating func reach(_ position: Position) -> PlaybackEffect {
        guard isPlaying else {
            return .nothing
        }
        let last: Position = self.position
        self.position = position
        isCountingIn = isCountingIn && position == last
        followMusic(from: last)
        return .nothing
    }

    /// Goes on with the next round, or stops at the start of the song if it is over.
    mutating func finishRound() -> PlaybackEffect {
        guard isPlaying else {
            return .nothing
        }
        guard let next: Round = nextRound else {
            isPlaying = false
            _ = start(at: .zero)
            return .stop
        }
        round = next
        position = round.start
        isCountingIn = false
        followMusic(from: position)
        return .nothing
    }

    /// Goes over to what the drummer now wants to repeat, without a stop.
    ///
    /// If it has the place that the drummer hears, the music goes on there, else it starts at once. A count-in that
    /// runs goes on or starts anew. Without music, the place stays if what repeats has it.
    mutating func changeLoop() -> PlaybackEffect {
        let ranges: [PositionRange] = loopRanges
        guard isPlaying, ranges.contains(where: { range in range.contains(self.position) }) else {
            return resume()
        }
        followMusic(from: position)
        guard ranges != round.ranges else {
            return .nothing
        }
        round = Round(
            ranges: ranges,
            start: position,
            tempoRatio: tempoRatio,
            countInBeats: isCountingIn ? round.countInBeats : 0
        )
        return .move
    }

    /// Starts what repeats at the place of the session if it has this place, else at its start.
    mutating func resume() -> PlaybackEffect {
        let isInside: Bool = loopRanges.contains { range in range.contains(self.position) }
        return start(at: isInside || stage == .song ? position : loopStart)
    }

    /// Prepares the round that starts at the given place of what repeats, and plays it if the player plays.
    ///
    /// The player counts in only if it does not play music yet.
    mutating func start(at place: Position) -> PlaybackEffect {
        round = makeRound(from: place, countsIn: isCountingIn || !isPlaying)
        isCountingIn = isPlaying && round.countInBeats > 0
        position = isPlaying ? round.start : place
        followMusic(from: position)
        return isPlaying ? .restart : .nothing
    }

    /// Returns a round of what repeats with the current tempo.
    ///
    /// It starts at the given place, or at the first one if it does not have this place. After a count-in, it starts at
    /// a bar line.
    func makeRound(from place: Position, countsIn: Bool) -> Round {
        let ranges: [PositionRange] = loopRanges
        let isInside: Bool = ranges.contains { range in range.contains(place) }
        let first: Position = isInside ? place : loopStart
        let bar: PracticeBar = song.practiceBars[song.practiceBarIndex(at: first)]
        let written: Int = bar.timeSignature.beats
        let isUsual: Bool = Self.usualCountInBeats.contains(written)
        let beats: Int = isUsual ? written : Self.standardCountInBeats
        // The player counts at most this number of beats, so a long bar is counted in only once.
        let mostBars: Int = Self.usualCountInBeats.upperBound / beats
        let bars: Int = settings.countInBars.clamped(to: PracticeSettings.supportedCountInBars)
        let countInBeats: Int = countsIn ? min(bars, mostBars) * beats : 0
        return Round(
            ranges: ranges,
            start: countInBeats > 0 ? bar.range.lowerBound : first,
            tempoRatio: tempoRatio,
            countInBeats: countInBeats
        )
    }
}
