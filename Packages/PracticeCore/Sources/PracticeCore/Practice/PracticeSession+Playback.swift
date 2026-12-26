extension PracticeSession {
    /// Starts or stops the player.
    ///
    /// A loop starts from its start, the whole song at the last bar line.
    mutating func togglePlayback() -> PlaybackEffect {
        guard !isPlaying else {
            isPlaying = false
            queuedStep = nil
            enter(at: stage == .song ? position : nil)
            return .stop
        }
        isPlaying = true
        let start: Position = song.practiceBars[song.practiceBarIndex(at: position)].range
            .lowerBound
        return enter(at: stage == .song && position < song.end ? start : nil)
    }

    /// Follows the player to a place.
    mutating func reach(_ position: Position) -> PlaybackEffect {
        self.position = position
        followMusic()
        return .nothing
    }

    /// Goes to a place of the whole song.
    mutating func goTo(_ position: Position) -> PlaybackEffect {
        stage = .song
        return enter(at: position)
    }

    /// Goes on with the next round: with the queued step, with the automation, or with the same loop.
    mutating func finishRound() -> PlaybackEffect {
        guard isPlaying else {
            return .nothing
        }
        finishedRounds += isRoundPartial ? 0 : 1
        isRoundPartial = false
        isSilentTurn.toggle()
        if let step: PracticeStep = queuedStep {
            queuedStep = nil
            take(step)
            return .nothing
        }
        guard stage != .song else {
            return finishSong()
        }
        if finishedRounds > 0, finishedRounds.isMultiple(of: Self.roundsPerStep) {
            switch settings.automation {
            case .faster where tempo < Tempo.original:
                take(.faster(tempo: min(tempo + Tempo.step, Tempo.original)))
                return .nothing

            case .next:
                _ = skip(1)
                return .nothing

            case .faster, .off:
                break
            }
        }
        repeatLoop()
        return .nothing
    }

    /// Starts the whole song again or stops at its end.
    mutating func finishSong() -> PlaybackEffect {
        isPlaying = settings.repeatsSong
        position = .zero
        followMusic()
        round = makeRound(ranges: [.zero..<song.end], countsIn: !isPlaying && countsInAtStart)
        return isPlaying ? .nothing : .stop
    }

    /// Prepares another round of the same loop.
    mutating func repeatLoop() {
        let planner: LoopPlanner = .init(song: song, settings: settings)
        position = loop.lowerBound
        round = makeRound(
            ranges: loopRanges,
            countsIn: settings.countIn == .everyRound
                || (settings.countIn == .onChange && hasLeadIn && planner.jumps(in: loopBars))
        )
    }

    /// Takes the next step, at once or with the next round if a loop plays; a second press takes it back.
    mutating func confirm() -> PlaybackEffect {
        let step: PracticeStep = nextStep
        guard stage != .song, isPlaying else {
            return take(step)
        }
        queuedStep = queuedStep == nil ? step : nil
        return .nothing
    }

    /// Takes a step and remembers the tempo that it confirms.
    @discardableResult
    mutating func take(_ step: PracticeStep) -> PlaybackEffect {
        if step.confirmsTempo {
            record.confirm(tempo, for: target)
        }
        switch step {
        case .faster(let tempo):
            record.setTempo(tempo, for: target)
            finishedRounds = 0
            repeatLoop()
            return .nothing

        case .loop(let range):
            return addLoop(range)

        case .nextSection(let index):
            stage = .section
            chooseSection(index)
            return enter(at: nil)

        case .nextSpot(let spot), .practise(let spot):
            stage = .fill
            return selectSpot(spot)

        case .song:
            return setStage(.song)

        case .widen(let stage):
            return setStage(stage)
        }
    }
}
