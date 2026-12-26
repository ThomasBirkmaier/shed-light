extension PracticeSession {
    /// The chosen place, or nothing if the song has none.
    public var spot: Spot? {
        song.spots.indices.contains(spotIndex) ? song.spots[spotIndex] : nil
    }

    /// The chosen section.
    public var section: Section { song.sections[sectionIndex] }

    /// What the drummer practises now.
    public var target: PracticeTarget {
        switch (stage, spot) {
        case (.fill, let spot?):
            .fill(spot: spot.twin ?? spot.id)

        case (.riff, let spot?):
            .riff(spot: spot.id)

        case (.song, _):
            .song

        case (.fill, nil), (.riff, nil), (.section, _):
            .section(start: section.range.lowerBound)
        }
    }

    /// The tempo of the target in percent of the original one.
    public var tempo: Int { record.progress[target]?.tempo ?? startTempo }

    /// The indices of the practice bars in the loop.
    public var loopBars: Range<Int> {
        let planner: LoopPlanner = .init(song: song, settings: settings)
        return switch (stage, spot) {
        case (.fill, let spot?):
            planner.fillBars(of: spot)

        case (.riff, let spot?):
            planner.riffBars(of: spot)

        case (.song, _):
            planner.songBars

        case (.fill, nil), (.riff, nil), (.section, _):
            planner.sectionBars(at: sectionIndex)
        }
    }

    /// The stretch of the song from the start to the end of the loop.
    public var loop: PositionRange {
        LoopPlanner(song: song, settings: settings).range(of: loopBars)
    }

    /// The round that follows the current one if nobody does anything, or nothing if the player stops then.
    public var nextRound: Round? {
        var next: Self = self
        next.isPlaying = true
        return next.handle(.finishRound) == .stop ? nil : next.round
    }

    /// The step that the button for the next step takes.
    ///
    /// In a loop, a press while the player plays queues the step for the next round, and another press takes it back.
    public var nextStep: PracticeStep {
        guard stage != .song else {
            return stepIntoLoop
        }
        let needed: Int = stage == .fill ? Tempo.enoughForFill : Tempo.original
        guard tempo >= needed else {
            return .faster(tempo: min(tempo + Tempo.step, Tempo.original))
        }
        guard let spot: Spot else {
            return .nextSection((sectionIndex + 1) % song.sections.count)
        }
        if stage.needsSpot, let wider: PracticeStage = stage.wider {
            return .widen(wider)
        }
        let others: ArraySlice<Spot> = song.spots[(spotIndex + 1)...] + song.spots[..<spotIndex]
        let open: Spot? = others.first { other in
            other.id != spot.id && self.record.best(for: .riff(spot: other.id)) < Tempo.original
        }
        return open.map { other in .nextSpot(other.id) } ?? .song
    }

    /// The strokes that the player plays in a round with drums.
    ///
    /// A drummer who plays from memory hears only the first bar of each section, to check the place.
    public var audibleNotes: [DrumNote] {
        guard settings.notation == .memory else {
            return song.notes
        }
        return song.sections.flatMap { section in
            self.song.notes(in: self.song.practiceBars[section.bars.lowerBound].range)
        }
    }

    /// The step from the whole song into a loop: to the place that just played or comes next, or else to the last bars.
    private var stepIntoLoop: PracticeStep {
        let bar: Int = song.practiceBarIndex(at: position)
        if let spot: Spot {
            let lastBar: Int = song.practiceBarIndex(at: spot.range.upperBound.advanced(by: -1))
            if !isPlaying || position < spot.range.lowerBound || bar - lastBar <= Self.recentBars {
                return .practise(spot.id)
            }
        }
        let bars: Range<Int> = max(bar - 1, 0)..<bar + 1
        return .loop(LoopPlanner(song: song, settings: settings).range(of: bars))
    }

    /// The tempo at which the drummer starts with a target that is new.
    ///
    /// A place starts slowly on its own, and a little below its best tempo within its riff.
    var startTempo: Int {
        switch (stage, spot) {
        case (.song, _):
            Tempo.original

        case (.fill, let spot?) where spot.kind != .transition:
            Tempo.firstTry

        case (.riff, let spot?) where spot.kind != .transition:
            max(record.best(for: .fill(spot: spot.twin ?? spot.id)) - Tempo.step, Tempo.firstRiff)

        case (.fill, _), (.riff, _), (.section, _):
            Tempo.enoughForFill
        }
    }
}
