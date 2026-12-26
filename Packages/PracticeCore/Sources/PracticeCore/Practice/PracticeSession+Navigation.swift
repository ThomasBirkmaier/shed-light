extension PracticeSession {
    /// Returns the index that lies some steps after the given one; after the last index comes the first.
    private static func wrapped(_ index: Int, by steps: Int, in count: Int) -> Int {
        ((index + steps % count) % count + count) % count
    }

    /// Chooses a place of the list.
    ///
    /// In a section or in the whole song, the place starts on its own.
    mutating func selectSpot(_ id: SpotID) -> PlaybackEffect {
        guard let index: Int = song.spotIndex(of: id) else {
            return .nothing
        }
        confirmQueuedTempo()
        stage = stage.needsSpot ? stage : .fill
        chooseSpot(index)
        return enter(at: nil)
    }

    /// Chooses a section.
    ///
    /// The whole song goes on from there, and any other stage becomes the section.
    mutating func selectSection(_ index: Int) -> PlaybackEffect {
        guard song.sections.indices.contains(index) else {
            return .nothing
        }
        guard stage != .song else {
            return enter(at: song.sections[index].range.lowerBound)
        }
        confirmQueuedTempo()
        stage = .section
        chooseSection(index)
        return enter(at: nil)
    }

    /// Goes some places or sections forward or back; after the last one, a loop goes on with the first.
    mutating func skip(_ count: Int) -> PlaybackEffect {
        confirmQueuedTempo()
        let sections: Int = song.sections.count
        switch stage {
        case .song:
            let index: Int = song.sectionIndex(at: position)
            return selectSection(min(max(index + min(max(count, -sections), sections), 0), sections - 1))

        case .fill where spot != nil, .riff where spot != nil:
            chooseSpot(Self.wrapped(spotIndex, by: count, in: song.spots.count))
            return enter(at: nil)

        case .fill, .riff, .section:
            return selectSection(Self.wrapped(sectionIndex, by: count, in: sections))
        }
    }

    /// Changes how much of the song the drummer practises at once.
    ///
    /// The whole song goes on a few bars before the place that the drummer leaves.
    mutating func setStage(_ stage: PracticeStage) -> PlaybackEffect {
        guard stage != self.stage, !stage.needsSpot || spot != nil else {
            return .nothing
        }
        confirmQueuedTempo()
        let old: PracticeStage = self.stage
        self.stage = stage
        switch (old, stage) {
        case (.fill, .song), (.riff, .song):
            let bar: Int = max((spot?.barIndex ?? 0) - Self.approachBars, 0)
            return enter(at: song.practiceBars[bar].range.lowerBound)

        case (_, .song):
            return enter(at: section.range.lowerBound)

        case (.song, .section):
            sectionIndex = song.sectionIndex(at: position)

        case (_, .fill), (_, .riff):
            chooseSpot(spotIndex)

        default:
            break
        }
        return enter(at: nil)
    }

    /// Starts the target from the given place, or a loop from its start.
    ///
    /// A song that plays starts at a bar line, and from its first bar if the place is its end.
    @discardableResult
    mutating func enter(at position: Position?) -> PlaybackEffect {
        queuedStep = nil
        finishedRounds = 0
        isRoundPartial = false
        isSilentTurn = false
        let place: Position = min(position ?? loopRanges.first?.lowerBound ?? .zero, song.end)
        let isAtEnd: Bool = place == song.end
        self.position =
            isPlaying
            ? (isAtEnd ? .zero : song.practiceBars[song.practiceBarIndex(at: place)].range.lowerBound)
            : place
        followMusic()
        round = makeRound(
            ranges: stage == .song
                ? [(isAtEnd ? .zero : self.position)..<song.end] : loopRanges,
            countsIn: countsInAtStart
        )
        return isPlaying ? .restart : .nothing
    }

    /// Chooses a place and the section that it belongs to.
    mutating func chooseSpot(_ index: Int) {
        spotIndex = index
        sectionIndex = spot?.sectionIndex ?? sectionIndex
    }

    /// Chooses a section and its first place.
    mutating func chooseSection(_ index: Int) {
        sectionIndex = index
        spotIndex = song.spots.firstIndex { spot in spot.sectionIndex == index } ?? spotIndex
    }

    /// In a section and in the whole song, chooses the place that plays, that played last or that comes next.
    ///
    /// A place counts from one bar before its start. A section with places of its own offers only those.
    mutating func followMusic() {
        guard !stage.needsSpot else {
            return
        }
        let spots: [Spot] = song.spots
        let own: [Int] = spots.indices.filter { index in
            self.stage == .section && spots[index].sectionIndex == self.sectionIndex
        }
        let offered: [Int] = own.isEmpty ? Array(spots.indices) : own
        let begun: Int? = offered.last { index in self.approach(to: spots[index]) <= self.position }
        spotIndex = begun ?? offered.first ?? 0
        if stage == .song {
            sectionIndex = song.sectionIndex(at: position)
        }
    }

    /// Returns the place that lies one bar before the given spot.
    private func approach(to spot: Spot) -> Position {
        spot.range.lowerBound.advanced(by: -song.practiceBars[spot.barIndex].range.length)
    }
}
