extension PracticeSession {
    /// Marks the practice bars with these indices, as far as the song has them, and repeats them.
    ///
    /// Without music, they wait at their start.
    mutating func loopBars(_ bars: Range<Int>) -> PlaybackEffect {
        guard let range: PositionRange = song.range(of: bars) else {
            return .nothing
        }
        record.loops.mark(range)
        return isPlaying ? changeLoop() : start(at: loop.lowerBound)
    }

    /// Moves the ends of the marking to these practice bars and repeats it.
    ///
    /// Without music, a marking that waits at its start still does so if it starts at another bar now.
    mutating func moveMarking(to bars: Range<Int>) -> PlaybackEffect {
        guard record.loops.marking != nil, let range: PositionRange = song.range(of: bars) else {
            return .nothing
        }
        let waitsAtStart: Bool = !isPlaying && stage == .marking && position == loop.lowerBound
        record.loops.mark(range)
        return waitsAtStart ? start(at: loop.lowerBound) : changeLoop()
    }

    /// Repeats a section.
    ///
    /// A marking that is on waits, but goes off if it lies elsewhere in the song.
    mutating func selectSection(_ index: Int) -> PlaybackEffect {
        guard song.sections.indices.contains(index) else {
            return .nothing
        }
        record.loops.repeatSection(at: song.sections[index].range.lowerBound)
        if marking?.bars.overlaps(loopBars) == false {
            record.loops.releaseMarking()
        }
        return changeLoop()
    }

    /// Releases what repeats.
    ///
    /// After a section, a marking that is on repeats again. Else the whole song goes on.
    mutating func releaseLoop() -> PlaybackEffect {
        guard stage != .song else {
            return .nothing
        }
        record.loops.release()
        return changeLoop()
    }

    /// Releases what repeats or brings it back, depending on the place that the drummer touched.
    ///
    /// The marking comes back if it has the place, or if it shares a bar with the section that repeats or that repeated
    /// last. Else a section is released or comes back. Without anything to bring back, the song goes on at the bar of
    /// the place.
    mutating func toggleLoop(at place: Position) -> PlaybackEffect {
        let bar: Int = song.practiceBarIndex(at: place)
        let marked: Range<Int>? = marking?.bars
        let isMarked: Bool = marked?.contains(bar) == true
        switch stage {
        case .marking:
            return releaseLoop()

        case .section:
            guard isMarked || marked?.overlaps(loopBars) == true else {
                return releaseLoop()
            }
            record.loops.repeatMarking()

        case .song:
            if isMarked || (marked != nil && restingSection == nil) {
                record.loops.repeatMarking()
            } else if restingSection != nil {
                record.loops.repeatSection()
            } else {
                return goTo(song.practiceBars[bar].range.lowerBound)
            }
        }
        return changeLoop()
    }
}
