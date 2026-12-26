extension PracticeSession {
    /// Repeats a fill with the bars around it.
    mutating func selectSpot(_ id: SpotID) -> PlaybackEffect {
        guard let index: Int = song.spotIndex(of: id) else {
            return .nothing
        }
        return selectSpot(at: index)
    }

    /// Repeats the fill with this index with the bars around it, and forgets the marked bars.
    ///
    /// Without music, another fill than before waits at its start.
    private mutating func selectSpot(at index: Int) -> PlaybackEffect {
        let isOther: Bool = index != spotIndex
        stage = .fill
        ownBars = nil
        chooseSpot(index)
        return !isPlaying && isOther ? start(at: loopStart) : changeLoop()
    }

    /// Repeats a section.
    mutating func selectSection(_ index: Int) -> PlaybackEffect {
        guard song.sections.indices.contains(index) else {
            return .nothing
        }
        stage = .section
        sectionIndex = index
        return changeLoop()
    }

    /// Repeats the practice bars with these indices, as far as the song has them.
    ///
    /// Without music, marked bars that wait at their start still do so if they start at another bar now.
    mutating func loopBars(_ bars: Range<Int>) -> PlaybackEffect {
        let own: Range<Int> = bars.clamped(to: song.practiceBars.indices)
        guard !own.isEmpty else {
            return .nothing
        }
        let waitsAtStart: Bool = !isPlaying && stage == .bars && position == loopStart
        ownBars = own
        stage = .bars
        return waitsAtStart ? start(at: loopStart) : changeLoop()
    }

    /// Changes how much of the song repeats.
    ///
    /// From the whole song, the drummer comes to the section that plays or to the fill that played last.
    mutating func setStage(_ stage: PracticeStage) -> PlaybackEffect {
        guard stage != self.stage else {
            return .nothing
        }
        switch stage {
        case .bars:
            return ownBars.map { bars in loopBars(bars) } ?? .nothing

        case .fill:
            return song.spots.isEmpty ? .nothing : selectSpot(at: spotIndex)

        case .section:
            return selectSection(sectionIndex)

        case .song:
            self.stage = .song
            return changeLoop()
        }
    }

    /// Goes to a place of the whole song; the last fill before it then counts as the one that played last.
    mutating func goTo(_ position: Position) -> PlaybackEffect {
        stage = .song
        let effect: PlaybackEffect = start(at: min(position, song.end))
        spotIndex = 0
        followMusic(from: .zero)
        return effect
    }

    /// Goes some fills, sections or marked stretches forward or back.
    ///
    /// After the last fill comes the first one.
    mutating func skip(_ count: Int) -> PlaybackEffect {
        switch stage {
        case .bars:
            return skipBars(count)

        case .fill:
            let fills: Int = song.spots.count
            return selectSpot(at: ((spotIndex + count % fills) % fills + fills) % fills)

        case .section:
            return selectSection(section(after: sectionIndex, by: count))

        case .song:
            return skipSections(count)
        }
    }

    /// Repeats as many bars as before that lie some lengths later or earlier, as far as the song goes.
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
        let current: Int = song.sectionIndex(at: position)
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

    /// Chooses a fill and the section that it belongs to.
    mutating func chooseSpot(_ index: Int) {
        spotIndex = index
        sectionIndex = song.spots[index].sectionIndex
    }

    /// Chooses the section that holds what repeats, and the fill that plays or that played last.
    ///
    /// A fill counts from one bar before its start. If the music has come to none since the given place, the fill of
    /// before stays. Marked bars and a section with fills of their own offer only those.
    mutating func followMusic(from start: Position) {
        switch stage {
        case .bars:
            sectionIndex = song.sectionIndex(at: loop.lowerBound)

        case .fill:
            return

        case .section:
            break

        case .song:
            sectionIndex = song.sectionIndex(at: position)
        }
        let offered: [Int] = offeredSpots
        let begun: Int? = offered.last { index in self.approach(to: index) <= self.position }
        if let begun: Int, approach(to: begun) >= start || !offered.contains(spotIndex) {
            spotIndex = begun
        } else if !offered.contains(spotIndex) {
            spotIndex = offered.first ?? 0
        }
    }

    /// Returns the place that lies one bar before the fill with the given index.
    private func approach(to index: Int) -> Position {
        let spot: Spot = song.spots[index]
        return spot.range.lowerBound.advanced(by: -song.practiceBars[spot.barIndex].range.length)
    }
}
