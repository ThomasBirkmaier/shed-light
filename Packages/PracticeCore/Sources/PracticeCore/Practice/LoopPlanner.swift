/// Works out which bars a loop has.
struct LoopPlanner {
    /// A riff starts at a multiple of this number of bars from the start of its section.
    private static let phraseBars: Int = 4

    /// The number of bars that a riff has at least before its place, and exactly after it.
    private static let riffBars: Int = 2

    /// The difference in quarter notes per minute above which the drummer needs a count-in.
    private static let audibleTempoJump: Double = 3

    /// The song of the loop.
    let song: Song

    /// The settings that shape the loop.
    let settings: PracticeSettings

    /// The bars of the whole song.
    var songBars: Range<Int> { song.practiceBars.indices }

    /// Returns the bars of a place with those that lead into it and follow it.
    ///
    /// A transition gets one bar more on each side, because it has no bar of its own. A loop of the drummer plays as it
    /// is.
    func fillBars(of spot: Spot) -> Range<Int> {
        guard spot.kind != .loop else {
            return bars(of: spot)
        }
        let lead: Int = settings.leadBars.clamped(to: PracticeSettings.supportedLeadBars)
        let tail: Int = settings.tailBars.clamped(to: PracticeSettings.supportedTailBars)
        let extra: Int = spot.kind == .transition ? 1 : 0
        let bars: Range<Int> = bars(of: spot)
        return (bars.lowerBound - lead - extra..<bars.upperBound + tail + extra).clamped(to: songBars)
    }

    /// Returns the bars of a place within its phrase of four bars and the two bars after it.
    func riffBars(of spot: Spot) -> Range<Int> {
        let sectionStart: Int = song.sections[spot.sectionIndex].bars.lowerBound
        let bars: Range<Int> = bars(of: spot)
        let latestStart: Int = bars.lowerBound - Self.riffBars
        let phrases: Int = max(latestStart - sectionStart, 0) / Self.phraseBars
        let start: Int = min(sectionStart + phrases * Self.phraseBars, latestStart)
        return (start..<bars.upperBound + Self.riffBars).clamped(to: songBars)
    }

    /// Returns the bars of a section, and the first bar of the next one if a fill leads into it.
    ///
    /// That bar is left out if the drummer wants no bar after a place.
    func sectionBars(at index: Int) -> Range<Int> {
        let section: Section = song.sections[index]
        let hasLanding: Bool =
            settings.tailBars > 0
            && song.spots.contains { spot in
                spot.kind == .fill && spot.sectionIndex == index && spot.leadsToNextSection
            }
        let end: Int = section.bars.upperBound + (hasLanding ? 1 : 0)
        return (section.bars.lowerBound..<end).clamped(to: songBars)
    }

    /// Returns the bars that a place touches; those of a transition are empty.
    private func bars(of spot: Spot) -> Range<Int> {
        guard !spot.range.isEmpty else {
            return spot.barIndex..<spot.barIndex
        }
        return spot.barIndex..<song.practiceBarIndex(at: spot.range.upperBound.advanced(by: -1)) + 1
    }

    /// Returns the stretch of the song that the given bars cover.
    func range(of bars: Range<Int>) -> PositionRange {
        guard let first: PracticeBar = song.practiceBars[bars].first,
            let last: PracticeBar = song.practiceBars[bars].last
        else {
            return .zero..<song.end
        }
        return first.range.lowerBound..<last.range.upperBound
    }

    /// Returns the stretches to play for the given bars of a section.
    ///
    /// Of a long rest only the last bar stays, unless the bars hold no stroke at all.
    func rangesWithoutRests(of bars: Range<Int>) -> [PositionRange] {
        let isSilent: Bool = song.rests.contains { rest in rest.clamped(to: bars) == bars }
        guard settings.skipsRests, !isSilent else {
            return [range(of: bars)]
        }
        var ranges: [PositionRange] = []
        var start: Int = bars.lowerBound
        for rest: Range<Int> in song.rests.map({ rest in rest.clamped(to: bars) })
        where rest.count >= Song.minimumRestBars {
            if start < rest.lowerBound {
                ranges.append(range(of: start..<rest.lowerBound))
            }
            start = rest.upperBound - 1
        }
        return ranges + [range(of: start..<bars.upperBound)]
    }

    /// Tells whether the tempo jumps at the start of the given bars if a round changes the percentage.
    func jumps(at bars: Range<Int>, from old: Int, to new: Int) -> Bool {
        let start: Double = song.tempoMap.beatsPerMinute(at: range(of: bars).lowerBound)
        return start * Double(abs(new - old)) > Self.audibleTempoJump * Double(Tempo.original)
    }

    /// Tells whether the tempo or the time signature jumps from the end of the given bars back to their start.
    ///
    /// Bars that stand for single quarter notes only accent the click, so their length is no jump.
    func jumps(in bars: Range<Int>) -> Bool {
        guard let first: PracticeBar = song.practiceBars[bars].first,
            let last: PracticeBar = song.practiceBars[bars].last
        else {
            return false
        }
        let startTempo: Double = song.tempoMap.beatsPerMinute(at: first.range.lowerBound)
        let endTempo: Double = song.tempoMap.beatsPerMinute(at: last.range.upperBound.advanced(by: -1))
        let (start, end): (TimeSignature, TimeSignature) = (first.timeSignature, last.timeSignature)
        return abs(startTempo - endTempo) > Self.audibleTempoJump
            || start.noteValue != end.noteValue
            || (start.beats != end.beats && !last.joinsQuarterBars)
    }
}
