extension PracticeSession {
    /// A bar with fewer beats is too short to count in with.
    private static let fewestCountInBeats: Int = 3

    /// The number of beats that count in before a bar that is too short.
    private static let standardCountInBeats: Int = 4

    /// The stretches of the loop without the rests that practising leaves out.
    var loopRanges: [PositionRange] {
        stage == .section
            ? LoopPlanner(song: song, settings: settings).rangesWithoutRests(of: loopBars)
            : [loop]
    }

    /// Tells whether the app counts in when the drummer starts.
    var countsInAtStart: Bool { settings.countIn != .never }

    /// Tells whether the drummer accepts to wait for a place.
    ///
    /// A loop of the drummer's own plays without a gap, like every loop if the drummer wants no bar before a place.
    var hasLeadIn: Bool { settings.leadBars > 0 && !(stage == .fill && spot?.kind == .loop) }

    /// Tells whether the drums play along in the current round.
    var playsDrums: Bool {
        switch settings.drums {
        case .alternating:
            !isSilentTurn

        case .never:
            false

        case .always:
            true
        }
    }

    /// Tells whether the current loop repeats.
    var repeats: Bool { stage != .song || settings.repeatsSong }

    /// Returns a round with the current tempo and drums.
    func makeRound(ranges: [PositionRange], countsIn: Bool) -> Round {
        let start: Position = ranges.first?.lowerBound ?? .zero
        let beats: Int = song.practiceBars[song.practiceBarIndex(at: start)].timeSignature.beats
        return Round(
            ranges: ranges,
            tempo: tempo,
            countInBeats: countsIn
                ? (beats < Self.fewestCountInBeats ? Self.standardCountInBeats : beats) : 0,
            playsDrums: playsDrums,
            repeats: repeats
        )
    }
}
