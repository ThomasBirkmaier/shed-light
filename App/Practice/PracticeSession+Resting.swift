import PracticeCore

extension PracticeSession {
    /// The bars that do not repeat and that a touch can bring back: those that the drummer marked, and the last
    /// section.
    var restingLoops: [RestingLoop] {
        let resting: Marking? = stage == .marking ? nil : marking
        let isLifted: Bool = stage == .section && resting?.bars.overlaps(loopBars) == true
        return [
            resting.map { marking in
                RestingLoop(
                    range: range(of: marking.bars),
                    isMarking: true,
                    isLifted: isLifted,
                    isWaiting: marking.isOn
                )
            },
            restingSection.map { bars in
                RestingLoop(range: range(of: bars), isMarking: false, isLifted: false, isWaiting: false)
            }
        ]
        .compactMap(\.self)
    }

    /// Returns the part of the song that some of its bars cover, in sixteenth notes from its start.
    private func range(of bars: Range<Int>) -> Range<Double> {
        let own: ArraySlice<PracticeBar> = song.practiceBars[bars]
        let start: Double = own.first?.range.lowerBound.sixteenths ?? 0
        return start..<max(start, own.last?.range.upperBound.sixteenths ?? start)
    }
}
