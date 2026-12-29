extension PracticeSession {
    /// Takes the length of the recordings in seconds, which the app may learn only after it opened the song.
    ///
    /// The song ends with its recordings, so it can get other bars at its end. Nothing may sound yet. If the
    /// drummer has started the song already, it still starts at the same place.
    public mutating func setRecordingDuration(_ duration: Double?) {
        guard duration != song.audioDuration else {
            return
        }
        let isStarted: Bool = isPlaying
        self = Self(song: song.with(audioDuration: duration), record: record, settings: settings)
        if isStarted {
            _ = togglePlayback()
        }
    }

    /// Prepares a started round anew that waited for its sound, so that it has the count-in that the drummer wants now.
    ///
    /// Nothing may sound yet.
    public mutating func renewStart() {
        if isPlaying {
            isCountingIn = true
            _ = start(at: position)
        }
    }

    /// Changes the settings; the round that plays goes on as it is.
    mutating func setSettings(_ settings: PracticeSettings) -> PlaybackEffect {
        self.settings = settings
        return isPlaying ? .nothing : resume()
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
        moveStrokes(to: record.placement.moving(shift, in: song.file))
    }

    /// Moves the strokes back to their place before the first shift; what the drummer changed moves with them.
    mutating func restoreStrokes() -> PlaybackEffect {
        record.placement.restored(in: song.file).map { placement in moveStrokes(to: placement) } ?? .nothing
    }

    /// Gives the strokes a place in the recording; what the drummer changed moves with them.
    private mutating func moveStrokes(to placement: SongPlacement) -> PlaybackEffect {
        let place: PlacementChange = .init(from: record.placement, to: placement, of: song.file)
        return change(place.moved(record.edits), at: placement)
    }

    /// Applies changes to the song; what repeats stays.
    ///
    /// If the strokes get another place in the song, the player starts anew there.
    private mutating func change(_ edits: SongEdits, at placement: SongPlacement) -> PlaybackEffect {
        let old: Self = self
        let place: PlacementChange = .init(from: record.placement, to: placement, of: song.file)
        record.edits = edits
        record.placement = placement
        song = song.with(edits: edits, placement: placement)
        record.loops = place.moved(record.loops, of: old.song).settled(in: song)
        guard place.keepsStrokes else {
            position = movedPosition(in: old, by: place)
            return resume()
        }
        position = min(position, song.end)
        // Another end of the recording can take the bar that plays from the song. The player still plays it to its end.
        guard !isPlaying || position < song.end else {
            return .nothing
        }
        return isPlaying && loop == old.loop ? .nothing : changeLoop()
    }

    /// Returns where the music goes on after the strokes got another place in the song.
    ///
    /// It goes on at the same stroke. In the empty bars, and if the song does not have this place any more, it goes on
    /// at the same second of the recording. A song that waits at its start still does so.
    private func movedPosition(in old: Self, by place: PlacementChange) -> Position {
        guard old.position > .zero else {
            return .zero
        }
        let isInEmptyBars: Bool = old.position.ticks < old.song.placement.leadIn
        let moved: Position = place.moved(old.position)
        guard isInEmptyBars || moved >= song.end else {
            return moved
        }
        let second: Double = old.song.tempoMap.seconds(at: old.position) + old.song.placement.audioOffset
        let heard: Position = song.tempoMap.position(atSeconds: second - song.placement.audioOffset)
        return min(heard, song.end.advanced(by: -1))
    }
}
