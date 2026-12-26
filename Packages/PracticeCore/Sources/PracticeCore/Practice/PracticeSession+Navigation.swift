extension PracticeSession {
    /// Goes to a place of the whole song, and releases what repeats.
    mutating func goTo(_ position: Position) -> PlaybackEffect {
        record.loops.releaseAll()
        return start(at: min(position, song.end))
    }

    /// Goes some sections or marked stretches forward or back.
    mutating func skip(_ count: Int) -> PlaybackEffect {
        switch stage {
        case .marking:
            skipBars(count)

        case .section:
            selectSection(section(after: sectionIndex, by: count))

        case .song:
            skipSections(count)
        }
    }

    /// Marks as many bars as before that lie some lengths later or earlier, as far as the song goes.
    private mutating func skipBars(_ count: Int) -> PlaybackEffect {
        let bars: Range<Int> = loopBars
        let songBars: Int = song.practiceBars.count
        let steps: Int = count.clamped(to: -songBars...songBars)
        let first: Int = (bars.lowerBound + steps * bars.count).clamped(to: 0...songBars - bars.count)
        return loopBars(first..<first + bars.count)
    }

    /// Goes to the start of another section of the whole song.
    ///
    /// Beyond the first bar of a section, the first step back only goes to the start of this section.
    private mutating func skipSections(_ count: Int) -> PlaybackEffect {
        let current: Int = sectionIndex
        let isBehindFirstBar: Bool =
            song.practiceBarIndex(at: position) > song.sections[current].bars.lowerBound
        let next: Int = section(after: current, by: count < 0 && isBehindFirstBar ? count + 1 : count)
        guard next != current || count < 0 else {
            return .nothing
        }
        return goTo(song.sections[next].range.lowerBound)
    }

    /// Returns the index of the section that lies some steps after the given one, as far as the song goes.
    private func section(after index: Int, by count: Int) -> Int {
        let sections: Int = song.sections.count
        return (index + count.clamped(to: -sections...sections)).clamped(to: 0...sections - 1)
    }
}
