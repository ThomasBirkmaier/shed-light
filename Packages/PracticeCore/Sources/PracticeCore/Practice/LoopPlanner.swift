/// Works out which bars a loop has.
struct LoopPlanner {
    /// The song of the loop.
    let song: Song

    /// The settings that shape the loop.
    let settings: PracticeSettings

    /// Returns the bars of a fill with those that lead into it and follow it, as far as the song has them.
    func fillBars(of spot: Spot) -> Range<Int> {
        let lead: Int = settings.leadBars.clamped(to: PracticeSettings.supportedLeadBars)
        let tail: Int = settings.tailBars.clamped(to: PracticeSettings.supportedTailBars)
        let bars: Range<Int> = bars(in: spot.range)
        return (bars.lowerBound - lead..<bars.upperBound + tail).clamped(to: song.practiceBars.indices)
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

    /// Returns the bars that the given stretch of the song touches.
    func bars(in range: PositionRange) -> Range<Int> {
        let last: Position = max(range.upperBound.advanced(by: -1), range.lowerBound)
        return song.practiceBarIndex(at: range.lowerBound)..<song.practiceBarIndex(at: last) + 1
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
}
