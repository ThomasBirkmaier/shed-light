/// A change of the place of a MIDI file in the recording, which moves what the drummer changed in the song.
struct PlacementChange {
    /// The length of the empty bars before the change in ticks.
    private let old: Int

    /// The length of the empty bars after the change in ticks.
    private let new: Int

    /// The length in ticks of the whole bars by which the recording comes later in the song.
    ///
    /// It is negative if the recording comes earlier.
    private let delay: Int

    /// Tells whether the strokes stay where they are in the song, so that only the recording moves.
    var keepsStrokes: Bool { old == new }

    /// Compares two places of the given file.
    init(from last: SongPlacement, to next: SongPlacement, of file: Score) {
        let bars: LeadIn = .init(of: file)
        let barLength: Int = bars.timeSignature.ticksPerBar
        let distance: Double = (last.audioOffset - next.audioOffset) / bars.seconds(for: barLength)
        old = last.leadIn
        new = next.leadIn
        delay = Int(distance.rounded()) * barLength
    }

    /// Returns the place of a stroke after the change.
    func moved(_ position: Position) -> Position { position.advanced(by: new - old) }

    /// Returns a stretch of the song after the change.
    ///
    /// What lies in the empty bars stays with the recording as far as the song has such bars. A stretch that ends with
    /// the empty bars has no stroke, so its end stays with the recording as well, and it is gone if the song loses all
    /// of its bars.
    private func moved(_ range: PositionRange) -> PositionRange? {
        let start: Position = movedStart(range.lowerBound)
        let end: Position =
            range.upperBound.ticks <= old ? nearestEmptyBar(to: range.upperBound) : moved(range.upperBound)
        return start < end ? start..<end : nil
    }

    /// Returns the start of a stretch after the change; in the empty bars it stays with the recording as well.
    func movedStart(_ start: Position) -> Position {
        start.ticks < old && !keepsStrokes ? nearestEmptyBar(to: start) : moved(start)
    }

    /// Returns what repeats in a song after its change, in the same way.
    ///
    /// A section that loses the empty bar at its start keeps its strokes, if it has any.
    func moved(_ loops: Loops, of last: @autoclosure () -> Song) -> Loops {
        guard !keepsStrokes else {
            return loops
        }
        return loops.moved(rangesBy: moved) { start in
            movedPlace(start) ?? remainingStart(ofSectionAt: start, in: last())
        }
    }

    /// Returns the start of what is left of a section whose own start is gone, or nothing if nothing is left.
    private func remainingStart(ofSectionAt start: Position, in last: Song) -> Position? {
        moved(last.sections[last.sectionIndex(at: start)].range)?.lowerBound
    }

    /// Returns the changes of the drummer after the same file got its new place.
    ///
    /// They go with the strokes. The start of a section in the empty bars stays with the recording, and is gone if the
    /// song loses its bar.
    func moved(_ edits: SongEdits) -> SongEdits {
        guard !keepsStrokes else {
            return edits
        }
        return edits.moved(to: movedPlace)
    }

    /// Returns a place after the change, or nothing if it lies in an empty bar that the song loses.
    private func movedPlace(_ position: Position) -> Position? {
        guard position.ticks < old else {
            return moved(position)
        }
        let ticks: Int = recordedTicks(of: position)
        return (0..<new).contains(ticks) ? Position(ticks: ticks) : nil
    }

    /// Returns where the bar of the recording at the given place lies after the change, counted in ticks.
    ///
    /// Empty bars at the start of the song stay there.
    private func recordedTicks(of position: Position) -> Int {
        position == .zero && old > 0 ? 0 : position.ticks + delay
    }

    /// Returns where the bar of the recording at the given place lies, or the nearest of the empty bars.
    private func nearestEmptyBar(to position: Position) -> Position {
        Position(ticks: min(recordedTicks(of: position), new))
    }
}
