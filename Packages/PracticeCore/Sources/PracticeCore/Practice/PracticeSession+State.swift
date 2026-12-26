extension PracticeSession {
    /// What repeats: the section if one is chosen, else the marking if it is on, else nothing but the whole song.
    public var stage: PracticeStage { record.loops.stage }

    /// The bars that the drummer marked last, or nothing if the drummer has marked none yet.
    ///
    /// They stay when something else repeats.
    public var marking: Marking? {
        record.loops.marking.map { marked in Marking(bars: song.bars(in: marked.range), isOn: marked.isOn) }
    }

    /// The practice bars of the released section that `toggleLoop` brings back, or nothing if there is none.
    ///
    /// Of two loops that share a bar, the marking comes back.
    public var restingSection: Range<Int>? {
        guard stage == .song, record.loops.isSectionLast, let bars: Range<Int> = chosenBars else {
            return nil
        }
        return marking?.bars.overlaps(bars) == true ? nil : bars
    }

    /// The index of the section that repeats or that holds the start of the marking that repeats.
    ///
    /// In the whole song it follows the music.
    public var sectionIndex: Int {
        song.sectionIndex(at: stage == .song ? position : loop.lowerBound)
    }

    /// The section with this index.
    public var section: Section { song.sections[sectionIndex] }

    /// The indices of the practice bars that repeat.
    public var loopBars: Range<Int> {
        let bars: Range<Int>? =
            switch stage {
            case .marking:
                marking?.bars

            case .section:
                chosenBars

            case .song:
                nil
            }
        return bars ?? song.practiceBars.indices
    }

    /// The stretch of the song from the start to the end of what repeats.
    public var loop: PositionRange { song.range(of: loopBars) ?? .zero..<song.end }

    /// The round that follows the current one if nobody does anything, or nothing if the song is over then.
    public var nextRound: Round? {
        let isOver: Bool = stage == .song && settings.repetition != .song
        return isOver ? nil : makeRound(from: loopStart, countsIn: false)
    }

    /// The place at which what repeats starts; it lies behind a rest that practising leaves out.
    var loopStart: Position { loopRanges.first?.lowerBound ?? .zero }

    /// The stretches of what repeats, without the rests that practising leaves out.
    var loopRanges: [PositionRange] {
        stage == .section && settings.skipsRests ? song.rangesWithoutRests(of: loopBars) : [loop]
    }

    /// The practice bars that repeat with the section that the drummer chose last, or nothing if there is none.
    private var chosenBars: Range<Int>? {
        record.loops.section.map { chosen in song.sections[song.sectionIndex(at: chosen.start)].bars }
    }
}
