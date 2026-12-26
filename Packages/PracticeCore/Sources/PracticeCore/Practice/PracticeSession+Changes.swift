extension PracticeSession {
    /// Changes the tempo of the target.
    ///
    /// The current round then no longer counts for the automation. A step that waits for the next round does not start,
    /// but the tempo that it confirms stays.
    mutating func setTempo(_ tempo: Int) -> PlaybackEffect {
        let chosen: Int = Tempo.supported(tempo)
        guard chosen != self.tempo else {
            return .nothing
        }
        confirmQueuedTempo()
        rememberTempo(chosen)
        finishedRounds = 0
        isRoundPartial = isPlaying
        updateRound()
        return .update
    }

    /// Returns the multiple of a step that lies this number of steps above the tempo, or below it.
    ///
    /// From a tempo between two multiples, the first step only goes to the next one.
    func steppedTempo(by steps: Int) -> Int {
        let limit: Int = Tempo.supported.upperBound
        let start: Int = steps < 0 ? tempo + Tempo.step - 1 : tempo
        return (start / Tempo.step + steps.clamped(to: -limit...limit)) * Tempo.step
    }

    /// Changes the settings.
    ///
    /// A change of the bars around a place starts its loop again.
    mutating func setSettings(_ settings: PracticeSettings) -> PlaybackEffect {
        let old: PracticeSettings = self.settings
        let oldRanges: [PositionRange] = loopRanges
        self.settings = settings
        guard isPlaying else {
            return enter(at: stage == .song ? position : nil)
        }
        guard stage == .song || loopRanges == oldRanges else {
            confirmQueuedTempo()
            return enter(at: nil)
        }
        if settings.drums != old.drums {
            isSilentTurn = false
        }
        if settings.automation != old.automation {
            finishedRounds = 0
        }
        updateRound()
        return .update
    }

    /// Brings the round that plays up to date without another start.
    mutating func updateRound() {
        round = Round(
            ranges: round.ranges,
            tempo: tempo,
            countInBeats: round.countInBeats,
            playsDrums: playsDrums,
            repeats: repeats
        )
    }

    /// Adds the bars that the stretch touches to the list and practises them at the current tempo.
    mutating func addLoop(_ range: PositionRange) -> PlaybackEffect {
        practise(wholeBars(of: range), insteadOf: nil, at: tempo)
    }

    /// Gives a loop of the drummer other bars and practises them at the tempo of the old ones.
    mutating func replaceLoop(_ id: SpotID, with range: PositionRange) -> PlaybackEffect {
        guard id.kind == .loop, let old: Spot = song.spots.first(where: { spot in spot.id == id }) else {
            return .nothing
        }
        return practise(
            wholeBars(of: range),
            insteadOf: old,
            at: record.progress[.fill(spot: id)]?.tempo ?? tempo
        )
    }

    /// Practises a loop, which can take the place of another one.
    ///
    /// A loop that the drummer practised before goes on at its own tempo.
    private mutating func practise(
        _ loop: PositionRange,
        insteadOf old: Spot?,
        at tempo: Int
    ) -> PlaybackEffect {
        confirmQueuedTempo()
        let id: SpotID = .init(kind: .loop, range: loop)
        var edits: SongEdits = record.edits
        if let old: Spot, old.id != id {
            remove(old, from: &edits)
            record.forget(.fill(spot: old.id))
        }
        if song.spotIndex(of: id) == nil {
            edits.loops.append(loop)
        }
        record.edits = edits
        song = song.with(edits: edits)
        if record.progress[.fill(spot: id)]?.tempo == nil {
            record.setTempo(tempo, for: .fill(spot: id))
        }
        stage = .fill
        return selectSpot(id)
    }

    /// Takes a loop of the drummer out of the changes.
    ///
    /// The song shows a loop only up to its end, but a loop from an earlier export can be longer.
    private func remove(_ loop: Spot, from edits: inout SongEdits) {
        edits.loops.removeAll { other in other.clamped(to: .zero..<self.song.end) == loop.range }
    }

    /// Returns the bars that the stretch touches.
    private func wholeBars(of range: PositionRange) -> PositionRange {
        let last: Position = max(range.upperBound.advanced(by: -1), range.lowerBound)
        let bars: Range<Int> =
            song.practiceBarIndex(at: range.lowerBound)..<song.practiceBarIndex(at: last) + 1
        return LoopPlanner(song: song, settings: settings).range(of: bars)
    }

    /// Takes a place out of the list.
    mutating func removeSpot(_ id: SpotID) -> PlaybackEffect {
        guard let spot: Spot = song.spots.first(where: { spot in spot.id == id }) else {
            return .nothing
        }
        var edits: SongEdits = record.edits
        if id.kind == .loop {
            remove(spot, from: &edits)
        } else {
            edits.removedSpots.insert(id)
        }
        return change(edits)
    }

    /// Brings back all fills and transitions.
    mutating func restoreSpots() -> PlaybackEffect {
        var edits: SongEdits = record.edits
        edits.removedSpots = []
        return change(edits)
    }

    /// Starts a section at the nearest bar line, or renames the one that starts there.
    mutating func addSectionStart(at position: Position, name: String) -> PlaybackEffect {
        let start: Position = song.nearestBarLine(to: position)
        var edits: SongEdits = record.edits
        edits.removedMarkers.remove(start)
        edits.addedMarkers.removeAll { marker in self.song.nearestBarLine(to: marker.position) == start }
        edits.addedMarkers.append(Marker(position: start, name: name))
        return change(edits)
    }

    /// Joins a section to the one before; the first one has none before it.
    mutating func removeSectionStart(at index: Int) -> PlaybackEffect {
        guard index > 0, song.sections.indices.contains(index) else {
            return .nothing
        }
        let start: Position = song.sections[index].range.lowerBound
        var edits: SongEdits = record.edits
        edits.removedMarkers.insert(start)
        edits.addedMarkers.removeAll { marker in self.song.nearestBarLine(to: marker.position) == start }
        return change(edits)
    }

    /// Applies changes to the song.
    ///
    /// What the drummer practises stays, if it still exists, and so does a step that waits for the next round. If the
    /// change takes the target away, the tempo that this step confirms stays.
    @discardableResult
    mutating func change(_ edits: SongEdits) -> PlaybackEffect {
        let old: Self = self
        record.edits = edits
        song = song.with(edits: edits)
        sectionIndex = song.sectionIndex(at: old.section.range.lowerBound)
        spotIndex =
            old.spot.flatMap { spot in self.song.spotIndex(of: spot.id) }
            ?? spotIndex.clamped(to: 0...max(song.spots.count - 1, 0))
        if stage.needsSpot, spot == nil {
            stage = .section
        }
        if stage.needsSpot {
            chooseSpot(spotIndex)
        }
        followMusic()
        guard stage == .song || target == old.target else {
            var left: Self = old
            left.confirmQueuedTempo()
            record = left.record
            record.edits = edits
            record.shareProgress(in: song)
            return enter(at: nil)
        }
        record.shareProgress(in: song)
        let step: PracticeStep? = old.queuedStep.map { step in updated(step, from: old.song) }
        guard stage == .song || loopRanges == old.loopRanges else {
            let effect: PlaybackEffect = enter(at: nil)
            queuedStep = step
            return effect
        }
        queuedStep = step
        updateRound()
        return isPlaying ? .update : .nothing
    }

    /// Returns a waiting step as it is after a change of the song.
    ///
    /// If the place or the section that it leads to is gone, that is the step that the app offers now.
    private func updated(_ step: PracticeStep, from old: Song) -> PracticeStep {
        switch step {
        case .nextSection(let index):
            let start: Position = old.sections[index].range.lowerBound
            let section: Section? = song.sections.first { section in section.range.lowerBound == start }
            return section.map { section in .nextSection(section.index) } ?? nextStep

        case .nextSpot(let spot) where song.spotIndex(of: spot) == nil:
            return nextStep

        case .faster, .loop, .nextSpot, .practise, .song, .widen:
            return step
        }
    }
}
