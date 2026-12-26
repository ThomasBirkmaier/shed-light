import PracticeCore

/// What a finger on the line of the song means.
///
/// Places are numbers of bars from the start of the song.
struct SongLineTouch {
    /// The bars that a resting finger makes repeat.
    struct Hold: Equatable {
        /// The bar under the finger.
        let bar: Int
        /// The bars that repeat.
        let bars: Range<Int>
        /// The fill with its lead and tail that these bars are, or nothing for other bars.
        let spot: SpotID?

        /// Returns what makes some bars repeat into which these bars grew: as long as nothing changed, it is the fill.
        func action(for bars: Range<Int>) -> PracticeAction {
            bars == self.bars ? spot.map(PracticeAction.selectSpot) ?? .loopBars(bars) : .loopBars(bars)
        }
    }

    /// A fill at its place.
    private struct Fill {
        /// Tells the fill from the others.
        let id: SpotID
        /// The place of the fill.
        let place: Range<Double>
    }

    /// How far in front of a fill a finger still hits it at most, in bars.
    private static let widestReach: Double = 0.4
    /// The number of bars that a resting finger makes repeat where there is no fill.
    private static let groupLength: Int = 4

    /// The state of practicing.
    let session: PracticeSession

    /// The song.
    private var song: Song { session.song }
    /// The number of bars of the song.
    private var barCount: Int { song.practiceBars.count }

    /// The fills in the order of the song.
    private var fills: [Fill] {
        song.spots.map { spot in
            Fill(id: spot.id, place: song.barPlaces(of: spot.range))
        }
    }

    /// Returns what a tap does: it loops a fill, lets go of the loop, or goes to another bar.
    ///
    /// A finger can miss a fill only in front of it, so that the first beat after the fill stays in reach.
    ///
    /// - Parameters:
    ///   - place: The place under the finger.
    ///   - reach: How far in front of a fill the finger still hits it.
    /// - Returns: The action, or nothing beside the song.
    func tap(at place: Double, reach: Double) -> PracticeAction? {
        guard place >= 0, place < Double(barCount) else {
            return nil
        }
        let near: Double = min(reach, Self.widestReach)
        let hit: Fill? =
            fills.first { fill in fill.place.contains(place) }
            ?? fills.first { fill in fill.place.lowerBound > place && fill.place.lowerBound - place <= near }
        let isInLoop: Bool = session.stage != .song && song.barPlaces(of: session.loop).contains(place)
        if isInLoop, session.stage != .section || hit == nil {
            return .setStage(.song)
        }
        return hit.map { fill in .selectSpot(fill.id) } ?? .goTo(start(ofBar: bar(at: place)))
    }

    /// Returns what a tap on the number of a fill does, or nothing if no number is near: it loops the fill, or lets go
    /// of it.
    func tapNumber(at place: Double, reach: Double) -> PracticeAction? {
        let nearest: Fill? = fills.min { first, second in
            abs(first.place.middle - place) < abs(second.place.middle - place)
        }
        guard let fill: Fill = nearest, abs(fill.place.middle - place) < reach else {
            return nil
        }
        return session.stage == .fill && session.spot?.id == fill.id ? .setStage(.song) : .selectSpot(fill.id)
    }

    /// Returns what a tap on the name of a section does: it loops the section, or lets go of it.
    func tapName(at place: Double) -> PracticeAction {
        let index: Int = section(at: place).index
        return session.stage == .section && session.sectionIndex == index
            ? .setStage(.song) : .selectSection(index)
    }

    /// Returns the bars that a resting finger makes repeat: a fill with its lead and tail, or else a group of bars
    /// counted from the start of the section.
    func hold(at place: Double) -> Hold {
        let bar: Int = bar(at: place)
        let fill: Spot? = song.spots.first { [song] spot in
            song.practiceBarIndices(of: spot.range).contains(bar)
        }
        if let spot: Spot = fill {
            var looped: PracticeSession = session
            _ = looped.handle(.selectSpot(spot.id))
            return Hold(bar: bar, bars: looped.loopBars, spot: spot.id)
        }
        let bars: Range<Int> = section(at: place).bars
        let start: Int = bar - (bar - bars.lowerBound) % Self.groupLength
        return Hold(bar: bar, bars: start..<min(start + Self.groupLength, bars.upperBound), spot: nil)
    }

    /// Returns the bars of a resting finger after it moved on: they grow on the side of the finger.
    func widen(_ hold: Hold, to place: Double) -> Range<Int> {
        let bar: Int = bar(at: place)
        let first: Int = max(0, hold.bars.lowerBound + min(0, bar - hold.bar))
        let last: Int = min(barCount, hold.bars.upperBound + max(0, bar - hold.bar))
        return first..<last
    }

    /// Returns the bars that repeat when an end of the loop moves to a bar line.
    func pull(_ side: LoopGrip.Side, to place: Double) -> Range<Int> {
        let old: Range<Int> = session.loopBars
        let line: Int = min(max(Int(place.rounded()), 0), barCount)
        return side == .start
            ? min(line, old.upperBound - 1)..<old.upperBound
            : old.lowerBound..<max(line, old.lowerBound + 1)
    }

    /// Returns what makes some bars repeat after an end of the loop moved.
    ///
    /// At a fill, that is the number of bars before or after every fill. An end within the fill, or farther away than
    /// a fill allows, makes an own range.
    func action(forPulled bars: Range<Int>) -> PracticeAction {
        guard session.stage == .fill, let spot: Spot = session.spot else {
            return .loopBars(bars)
        }
        let fill: ClosedRange<Int> = song.practiceBarIndices(of: spot.range)
        let lead: Int = fill.lowerBound - bars.lowerBound
        let tail: Int = bars.upperBound - 1 - fill.upperBound
        guard PracticeSettings.supportedLeadBars.contains(lead),
            PracticeSettings.supportedTailBars.contains(tail)
        else {
            return .loopBars(bars)
        }
        var settings: PracticeSettings = session.settings
        settings.leadBars = lead
        settings.tailBars = tail
        return .setSettings(settings)
    }

    /// Returns the index of the bar at a place, or of the nearest one.
    private func bar(at place: Double) -> Int {
        Int(place.clamped(to: 0...Double(max(barCount - 1, 0))))
    }

    /// Returns the start of a bar.
    private func start(ofBar index: Int) -> Position {
        song.practiceBars[index].range.lowerBound
    }

    /// Returns the section at a place.
    private func section(at place: Double) -> Section {
        song.sections[song.sectionIndex(at: start(ofBar: bar(at: place)))]
    }
}
