import PracticeCore

/// The overview of the whole song.
extension PracticeModel {
    /// Does what the drummer wants with a touch on the overview.
    func handle(_ gesture: OverviewGesture) {
        switch gesture {
        case .goTo(let bar):
            goTo(bar: bar)

        case .learnLevels(let levels):
            overview?.setLevels(levels)

        case .mark(let bars, let movesEnd):
            overview?.mark(bars, movesEnd: movesEnd)

        case .markSection(let index):
            let bars: Range<Int> = session.song.sections[index].bars
            overview?.mark(bars.lowerBound...(bars.upperBound - 1), movesEnd: false)

        case .zoom(let barsPerLine):
            overview?.zoom(to: barsPerLine)
        }
    }

    /// Shows the whole song in the place of the notes.
    func openOverview() {
        overview = OverviewModel(session: session)
    }

    /// Takes the mark in the overview away and returns to the whole song.
    func closeLoop() {
        overview?.unmark()
        if session.stage != .song {
            send(.setStage(.song))
        }
    }

    /// Plays the marked bars of the overview in a loop and shows their notes.
    func playMarkedBars() {
        guard let overview: OverviewModel else {
            return
        }
        if let action: PracticeAction = overview.loopAction(for: session) {
            send(action)
        }
        self.overview = nil
        if !session.isPlaying {
            send(.togglePlayback)
        }
    }

    /// Goes to a bar in the overview, and leaves the loop if the bar lies outside.
    ///
    /// A loop that holds the bar plays on, because it always plays from its start to its end.
    private func goTo(bar: Int) {
        let place: PracticeCore.Position = session.song.practiceBars[bar].range.lowerBound
        if session.stage != .song {
            guard !session.loop.contains(place) else {
                return
            }
            closeLoop()
        } else if overview?.selection?.contains(bar) == false {
            overview?.unmark()
        }
        send(.goTo(place))
    }
}
