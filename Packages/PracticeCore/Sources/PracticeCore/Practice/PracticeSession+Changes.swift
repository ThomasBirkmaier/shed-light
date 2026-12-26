extension PracticeSession {
    /// Changes the settings.
    ///
    /// Without music, what waits at its start still does so if it starts at another bar now.
    mutating func setSettings(_ settings: PracticeSettings) -> PlaybackEffect {
        let old: [PositionRange] = loopRanges
        let waitsAtStart: Bool = !isPlaying && position == loopStart
        self.settings = settings
        guard isPlaying, loopRanges == old else {
            return waitsAtStart ? start(at: loopStart) : changeLoop()
        }
        return .nothing
    }

    /// Takes a fill out of the list.
    mutating func removeSpot(_ id: SpotID) -> PlaybackEffect {
        guard song.spotIndex(of: id) != nil else {
            return .nothing
        }
        var edits: SongEdits = record.edits
        edits.removedSpots.insert(id)
        return change(edits)
    }

    /// Brings back all removed fills.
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

    /// Applies changes to the song; what repeats stays, if it still exists.
    ///
    /// If the fill that repeats is gone, the next one repeats, or the one before it if it was the last one. Without any
    /// fill, its section repeats.
    private mutating func change(_ edits: SongEdits) -> PlaybackEffect {
        let old: Self = self
        let oldRanges: [PositionRange] = loopRanges
        record.edits = edits
        song = song.with(edits: edits)
        // Without quarter bars before a new section, other bars can have the same index.
        ownBars = old.ownBars.map { bars in
            let range: PositionRange = LoopPlanner(song: old.song, settings: old.settings).range(of: bars)
            return LoopPlanner(song: self.song, settings: self.settings).bars(in: range)
        }
        sectionIndex = song.sectionIndex(at: old.section.range.lowerBound)
        spotIndex =
            old.spot.flatMap { spot in self.song.spotIndex(of: spot.id) }
            ?? min(old.spotIndex, max(song.spots.count - 1, 0))
        if stage == .fill {
            if song.spots.isEmpty {
                stage = .section
            } else {
                chooseSpot(spotIndex)
            }
        }
        guard isPlaying, loopRanges == oldRanges else {
            return changeLoop()
        }
        followMusic(from: position)
        return .nothing
    }
}
