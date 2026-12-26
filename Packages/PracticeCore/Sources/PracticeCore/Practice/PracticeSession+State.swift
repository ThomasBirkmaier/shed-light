extension PracticeSession {
    /// The fill that repeats or that played last, or nothing if the song has none.
    ///
    /// In a section it is one of the section if there is any, and before the first fill it is the first one.
    public var spot: Spot? {
        song.spots.indices.contains(spotIndex) ? song.spots[spotIndex] : nil
    }

    /// The indices of the fills within what repeats, or of all fills if it has none.
    var offeredSpots: [Int] {
        let own: [Int] = song.spots.indices.filter { index in
            self.stage == .song || self.loopBars.contains(self.song.spots[index].barIndex)
        }
        return own.isEmpty ? .init(song.spots.indices) : own
    }

    /// The section that repeats or that holds the place that repeats; in the whole song, the one that plays.
    public var section: Section { song.sections[sectionIndex] }

    /// The indices of the practice bars that repeat.
    public var loopBars: Range<Int> {
        let planner: LoopPlanner = .init(song: song, settings: settings)
        return switch (stage, spot, ownBars) {
        case (.fill, let spot?, _):
            planner.fillBars(of: spot)

        case (.bars, _, let bars?):
            bars

        case (.section, _, _):
            section.bars

        case (.bars, _, nil), (.fill, nil, _), (.song, _, _):
            song.practiceBars.indices
        }
    }

    /// The stretch of the song from the start to the end of what repeats.
    public var loop: PositionRange {
        LoopPlanner(song: song, settings: settings).range(of: loopBars)
    }

    /// The round that follows the current one if nobody does anything, or nothing if the song is over then.
    public var nextRound: Round? {
        let isOver: Bool = stage == .song && settings.repetition != .song
        return isOver ? nil : makeRound(from: loopStart, countsIn: false)
    }

    /// The place at which what repeats starts; it lies behind a rest that practising leaves out.
    var loopStart: Position { loopRanges.first?.lowerBound ?? .zero }

    /// The stretches of what repeats, without the rests that practising leaves out.
    var loopRanges: [PositionRange] {
        stage == .section
            ? LoopPlanner(song: song, settings: settings).rangesWithoutRests(of: loopBars)
            : [loop]
    }
}
