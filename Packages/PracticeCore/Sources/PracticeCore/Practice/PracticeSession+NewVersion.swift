extension PracticeSession {
    /// Goes to where the drummer was in the last version of the song, so that new files do not end a loop.
    ///
    /// - Parameter old: The session with the last version, without music.
    /// - Returns: This session at the same place and with the same loop. If the bars or the fill are gone, the whole
    ///   song repeats.
    public func resumed(from old: Self) -> Self {
        var new: Self = self
        new.ownBars = marks(of: old)
        new.sectionIndex = song.sectionIndex(at: bars(at: old.section.range, in: old.song).lowerBound)
        let spot: Int? = old.spot.flatMap { spot in fill(near: place(of: spot.id.start, in: old.song)) }
        new.spotIndex = spot ?? min(old.spotIndex, max(song.spots.count - 1, 0))
        let isGone: Bool = old.stage == .bars && new.ownBars == nil || old.stage == .fill && spot == nil
        new.stage = isGone ? .song : old.stage
        new.position = min(place(of: old.position, in: old.song), song.end)
        _ = new.changeLoop()
        return new
    }

    /// Tells whether everything goes with the strokes, because the MIDI file is the same or its place was not known.
    private func followsStrokes(of last: Song) -> Bool {
        song.file == last.file || !last.placement.isKnown
    }

    /// Returns where some bars of the last version lie in this one.
    private func bars(at range: PositionRange, in last: Song) -> PositionRange {
        guard followsStrokes(of: last) else {
            return FileChange(from: last, to: song).movedBars(range)
        }
        return PlacementChange(from: last.placement, to: song.placement, of: song.file).moved(range)
    }

    /// Returns where a place of the last version lies in this one.
    private func place(of position: Position, in last: Song) -> Position {
        guard followsStrokes(of: last) else {
            return FileChange(from: last, to: song).moved(position)
        }
        return bars(at: position..<position, in: last).lowerBound
    }

    /// Finds the fill that starts at a place or less than a quarter note away from it.
    private func fill(near place: Position) -> Int? {
        song.spots.indices
            .map { index in (index, abs(song.spots[index].id.start.ticks - place.ticks)) }
            .filter { _, distance in distance < Position.ticksPerQuarter }
            .min { first, second in first.1 < second.1 }?
            .0
    }

    /// Finds the bars that lie where the drummer marked some in the last version of the song.
    private func marks(of old: Self) -> Range<Int>? {
        let range: PositionRange? = old.ownBars.map { bars in
            self.bars(at: LoopPlanner(song: old.song, settings: old.settings).range(of: bars), in: old.song)
        }
        guard let range: PositionRange, !range.isEmpty, range.lowerBound < song.end else {
            return nil
        }
        return LoopPlanner(song: song, settings: settings).bars(in: range)
    }
}
