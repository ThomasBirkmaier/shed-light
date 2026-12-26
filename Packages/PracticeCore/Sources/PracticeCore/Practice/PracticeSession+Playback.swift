extension PracticeSession {
    /// The number of beats with which the app counts in a bar that is too short or too long for it.
    private static let standardCountInBeats: Int = 4

    /// The numbers of beats of a bar with which the app counts it in.
    private static let usualCountInBeats: ClosedRange<Int> = 3...16

    /// Starts or stops the player.
    ///
    /// A loop starts from its start, the whole song at the last bar line.
    mutating func togglePlayback() -> PlaybackEffect {
        let wasPlaying: Bool = isPlaying
        isPlaying = !wasPlaying
        isCountingIn = isPlaying
        let effect: PlaybackEffect = start(at: stage == .song ? position : nil)
        return wasPlaying ? .stop : effect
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
        position = round.ranges.first?.lowerBound ?? .zero
        isCountingIn = false
        followMusic(from: position)
        return .nothing
    }

    /// Goes over to what the drummer now wants to repeat, without a stop.
    ///
    /// If the drummer hears a place of it, the music goes on there, else it starts at once. A count-in that runs goes
    /// on or starts anew.
    mutating func changeLoop() -> PlaybackEffect {
        let ranges: [PositionRange] = loopRanges
        guard isPlaying, ranges.contains(where: { range in range.contains(self.position) }) else {
            return start(at: stage == .song ? position : nil)
        }
        followMusic(from: position)
        guard ranges != round.ranges else {
            return .nothing
        }
        round = Round(
            ranges: ranges,
            tempoRatio: tempoRatio,
            countInBeats: isCountingIn ? round.countInBeats : 0
        )
        return .move
    }

    /// Starts the whole song at the given place, or a loop at its start.
    ///
    /// A song that plays starts at a bar line, and from its first bar if the place is its end. The player counts in
    /// only if it does not play music yet.
    mutating func start(at place: Position?) -> PlaybackEffect {
        let ranges: [PositionRange] = loopRanges
        let first: Position = ranges.first?.lowerBound ?? .zero
        let end: Position = ranges.last?.upperBound ?? .zero
        let wanted: Position = min(place ?? first, end)
        let barLine: Position =
            wanted == end ? first : song.practiceBars[song.practiceBarIndex(at: wanted)].range.lowerBound
        position = isPlaying ? barLine : wanted
        followMusic(from: position)
        round = makeRound(
            ranges: stage == .song ? [barLine..<end] : ranges,
            countsIn: isCountingIn || !isPlaying
        )
        return isPlaying ? .restart : .nothing
    }

    /// Returns a round with the current tempo.
    func makeRound(ranges: [PositionRange], countsIn: Bool) -> Round {
        let start: Position = ranges.first?.lowerBound ?? .zero
        let written: Int = song.practiceBars[song.practiceBarIndex(at: start)].timeSignature.beats
        let isUsual: Bool = Self.usualCountInBeats.contains(written)
        let beats: Int = isUsual ? written : Self.standardCountInBeats
        // The player counts at most this number of beats, so a long bar is counted in only once.
        let mostBars: Int = Self.usualCountInBeats.upperBound / beats
        let bars: Int = settings.countInBars.clamped(to: PracticeSettings.supportedCountInBars)
        return Round(
            ranges: ranges,
            tempoRatio: tempoRatio,
            countInBeats: countsIn ? min(bars, mostBars) * beats : 0
        )
    }
}
