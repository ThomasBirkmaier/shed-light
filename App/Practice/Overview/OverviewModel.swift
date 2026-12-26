import Observation
import PracticeCore

/// The state of the overview, in which a drummer sees the whole song and marks bars for a loop.
@Observable
final class OverviewModel {
    /// The marked bars, or nothing if none are.
    private(set) var selection: ClosedRange<Int>?
    /// The number of bars in a line, or nothing while the whole song is on the screen.
    private(set) var barsPerLine: Int?
    /// The numbers of bars in a line that fit the screen, from the smallest to the largest bars.
    private(set) var levels: [Int] = []
    /// The loop of the drummer whose ends move, or nothing if the marked bars become a loop of their own.
    @ObservationIgnored private var editedLoop: SpotID?

    /// The index of the present level.
    private var level: Int { barsPerLine.flatMap(levels.firstIndex(of:)) ?? 0 }

    /// Tells whether the bars can become smaller.
    var canZoomOut: Bool { level > 0 }

    /// Tells whether the bars can become larger.
    var canZoomIn: Bool { level + 1 < levels.count }

    /// Opens the overview; the bars that the loop plays are marked from the start.
    init(session: PracticeSession) {
        guard session.stage != .song else {
            return
        }
        selection = session.song.practiceBarIndices(of: session.loop)
        if session.stage == .fill, let spot: Spot = session.spot, spot.kind == .loop {
            editedLoop = spot.id
        }
    }

    /// Marks bars.
    ///
    /// - Parameters:
    ///   - bars: The indices of the first and the last bar.
    ///   - movesEnd: Tells whether the drummer moves an end of the bars that were marked before.
    func mark(_ bars: ClosedRange<Int>, movesEnd: Bool) {
        selection = bars
        if !movesEnd {
            editedLoop = nil
        }
    }

    /// Takes the mark away.
    func unmark() {
        selection = nil
        editedLoop = nil
    }

    /// Learns which numbers of bars in a line fit the screen.
    func setLevels(_ levels: [Int]) {
        if levels != self.levels {
            self.levels = levels
        }
    }

    /// Makes the bars larger or smaller by one step.
    func zoom(by steps: Int) {
        guard !levels.isEmpty else {
            return
        }
        zoom(to: levels[min(max(level + steps, 0), levels.count - 1)])
    }

    /// Puts a number of bars in a line.
    func zoom(to barsPerLine: Int) {
        self.barsPerLine = barsPerLine == levels.first ? nil : barsPerLine
    }

    /// Returns the marked part of a song.
    func range(in song: Song) -> PositionRange? {
        selection.map { bars in
            song.practiceBars[bars.lowerBound].range
                .lowerBound..<song.practiceBars[bars.upperBound].range.upperBound
        }
    }

    /// Tells whether the marked bars are the ones that the loop plays already.
    func isLoop(of session: PracticeSession) -> Bool {
        session.stage != .song && range(in: session.song) == session.loop
    }

    /// Returns what makes a loop of the marked bars, or nothing if the loop plays them already.
    func loopAction(for session: PracticeSession) -> PracticeAction? {
        guard let range: PositionRange = range(in: session.song), !isLoop(of: session) else {
            return nil
        }
        return editedLoop.map { loop in .replaceLoop(loop, with: range) } ?? .addLoop(range)
    }
}
