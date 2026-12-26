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
        return change(edits, at: record.placement)
    }

    /// Brings back all removed fills.
    mutating func restoreSpots() -> PlaybackEffect {
        var edits: SongEdits = record.edits
        edits.removedSpots = []
        return change(edits, at: record.placement)
    }

    /// Starts a section at the nearest bar line, or renames the one that starts there.
    mutating func addSectionStart(at position: Position, name: String) -> PlaybackEffect {
        let start: Position = song.nearestBarLine(to: position)
        var edits: SongEdits = record.edits
        edits.removedMarkers.remove(start)
        edits.addedMarkers.removeAll { marker in self.song.nearestBarLine(to: marker.position) == start }
        edits.addedMarkers.append(Marker(position: start, name: name))
        return change(edits, at: record.placement)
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
        return change(edits, at: record.placement)
    }

    /// Moves the strokes to another place of the recording; what the drummer changed moves with them.
    mutating func moveStrokes(by shift: StrokeShift) -> PlaybackEffect {
        let placement: SongPlacement = record.placement.moving(shift, in: song.file)
        let place: PlacementChange = .init(from: record.placement, to: placement, of: song.file)
        return change(place.moved(record.edits), at: placement)
    }

    /// Applies changes to the song; what repeats stays, if it still exists.
    ///
    /// If the fill that repeats is gone, the next one repeats, or the one before it if it was the last one. Without any
    /// fill, its section repeats. If the strokes get another place in the song, the player starts anew there.
    private mutating func change(_ edits: SongEdits, at placement: SongPlacement) -> PlaybackEffect {
        let old: Self = self
        let place: PlacementChange = .init(from: record.placement, to: placement, of: song.file)
        let oldRanges: [PositionRange] = loopRanges
        record.edits = edits
        record.placement = placement
        song = song.with(edits: edits, placement: placement)
        position = place.keepsStrokes ? min(position, song.end) : movedPosition(in: old, by: place)
        // Without quarter bars before a new section, other bars can have the same index.
        ownBars = old.ownBars.map { bars in
            let range: PositionRange = LoopPlanner(song: old.song, settings: old.settings).range(of: bars)
            return LoopPlanner(song: self.song, settings: self.settings).bars(in: place.moved(range))
        }
        sectionIndex = song.sectionIndex(at: place.moved(old.section.range).lowerBound)
        spotIndex =
            old.spot.flatMap { spot in self.song.spotIndex(of: SpotID(start: place.moved(spot.id.start))) }
            ?? min(old.spotIndex, max(song.spots.count - 1, 0))
        if stage == .fill {
            if song.spots.isEmpty {
                stage = .section
            } else {
                chooseSpot(spotIndex)
            }
        }
        guard place.keepsStrokes else {
            return resume()
        }
        // Another end of the recording can take the bar that plays from the song. The player still plays it to its end.
        guard !isPlaying || position < song.end else {
            return .nothing
        }
        guard isPlaying, loopRanges == oldRanges else {
            return changeLoop()
        }
        followMusic(from: position)
        return .nothing
    }

    /// Returns where the music goes on after the strokes got another place in the song.
    ///
    /// It goes on at the same stroke. In the empty bars, and if the song does not have this place any more, it goes on
    /// at the same second of the recording. A song that waits at its start still does so.
    private func movedPosition(in old: Self, by place: PlacementChange) -> Position {
        let isInEmptyBars: Bool = old.position.ticks < old.song.placement.leadIn
        let moved: Position = place.moved(old.position)
        guard isInEmptyBars || moved >= song.end else {
            return moved
        }
        guard !isInEmptyBars || old.position > .zero else {
            return .zero
        }
        let second: Double = old.song.tempoMap.seconds(at: old.position) + old.song.placement.audioOffset
        let heard: Position = song.tempoMap.position(atSeconds: second - song.placement.audioOffset)
        return min(heard, song.end.advanced(by: -1))
    }
}
