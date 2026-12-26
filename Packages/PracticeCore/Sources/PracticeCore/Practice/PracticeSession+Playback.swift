extension PracticeSession {
    /// Starts or stops the player.
    ///
    /// A loop starts from its start, the whole song at the last bar line.
    mutating func togglePlayback() -> PlaybackEffect {
        let wasPlaying: Bool = isPlaying
        confirmQueuedTempo()
        isPlaying = !wasPlaying
        let effect: PlaybackEffect = enter(at: stage == .song ? position : nil)
        return wasPlaying ? .stop : effect
    }

    /// Follows the player to a place.
    mutating func reach(_ position: Position) -> PlaybackEffect {
        self.position = position
        followMusic()
        return .nothing
    }

    /// Goes to a place of the whole song.
    mutating func goTo(_ position: Position) -> PlaybackEffect {
        confirmQueuedTempo()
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
                rememberTempo(min(tempo + Tempo.step, Tempo.original))
                finishedRounds = 0

            case .next where (stage == .section ? song.sections.count : song.spots.count) > 1:
                _ = skip(1)
                return .nothing

            case .faster, .next, .off:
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
        round = makeRound(
            ranges: [.zero..<song.end],
            countsIn: isPlaying ? settings.countIn == .everyRound : countsInAtStart
        )
        return isPlaying ? .nothing : .stop
    }

    /// Prepares another round of the same loop.
    mutating func repeatLoop() {
        let planner: LoopPlanner = .init(song: song, settings: settings)
        position = loopRanges.first?.lowerBound ?? .zero
        let bars: Range<Int> = song.practiceBarIndex(at: position)..<loopBars.upperBound
        let hasJump: Bool =
            planner.jumps(in: bars) || planner.jumps(at: bars, from: round.tempo, to: tempo)
        round = makeRound(
            ranges: loopRanges,
            countsIn: settings.countIn == .everyRound
                || (settings.countIn == .onChange && hasLeadIn && hasJump)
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
            confirmTempo()
        }
        switch step {
        case .faster(let tempo):
            rememberTempo(tempo)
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
            return selectSpot(spot)

        case .song:
            return setStage(.song)

        case .widen(let stage):
            return setStage(stage)
        }
    }

    // MARK: Progress

    /// Remembers the tempo at which the target and those that share its progress play next.
    mutating func rememberTempo(_ tempo: Int) {
        for target: PracticeTarget in [target] + sharingTargets {
            record.setTempo(tempo, for: target)
        }
    }

    /// Remembers that the drummer can play the target and those that share its progress at the current tempo.
    private mutating func confirmTempo() {
        let tempo: Int = tempo
        for target: PracticeTarget in [target] + sharingTargets {
            record.confirm(tempo, for: target)
        }
    }

    /// Remembers the tempo that a waiting step confirms, before the drummer leaves the loop without that step.
    mutating func confirmQueuedTempo() {
        if queuedStep?.confirmsTempo == true {
            confirmTempo()
        }
        queuedStep = nil
    }
}
