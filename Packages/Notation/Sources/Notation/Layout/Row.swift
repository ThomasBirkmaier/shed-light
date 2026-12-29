/// A few bars of the song, as every style of notation receives them.
///
/// The rows of a song stand side by side and look like one long line of music.
public struct Row: Sendable {
    /// The time that the row shows, in sixteenth notes from the start of the song.
    public let range: Range<Double>
    /// The width of the row in points.
    public let width: Double
    /// The height of the row in points.
    public let height: Double
    /// The bars of the row and the one after it.
    let measures: [Measure]
    /// The bars of the row that show their captions in place of their hits.
    let captionedMeasures: [Measure]
    /// The hits of the row and those shortly before and after it.
    let notes: [Note]
    /// The lines of the song, so that each of them keeps its height in every row.
    let lanes: Set<Lane>
    /// The times of the fills that reach into the row.
    let fills: [Range<Double>]
    /// The width of one sixteenth note in points.
    public let scale: Double
    /// The height in points that a mark gets at most.
    let largestMark: Double
    /// The height in points of the line of a drum.
    let laneHeight: Double

    /// The hits of the row itself.
    var ownNotes: [Note] {
        notes.filter { contains($0.position) }
    }

    /// The beats of the row in the order of their time.
    var beats: [Beat] {
        measures.flatMap(\.beats).filter { $0.start < range.upperBound - Timing.tolerance }
    }

    /// The time from a hit to the nearest other one that needs room beside it.
    ///
    /// The other hit of a flam needs none: it stands behind the loud one, which would otherwise look like the smallest
    /// hit of the bar.
    ///
    /// - Parameters:
    ///   - note: The hit.
    ///   - sharesRoom: Whether another hit stands on the same place of the row as this one.
    /// - Returns: The time in sixteenth notes, or nothing if no other hit needs room.
    func way(from note: Note, among sharesRoom: (Note) -> Bool) -> Double? {
        let middle = notes.partitioningIndex { $0.position >= note.position }
        let before = notes[..<middle].last { other in
            let isGraceNote = other.stroke.velocity < note.stroke.velocity
            let least = isGraceNote ? Timing.graceNote : Timing.doubleHit
            return note.position - other.position >= least && sharesRoom(other)
        }
        let after = notes[middle...].first { other in
            other.position - note.position >= Timing.doubleHit && sharesRoom(other)
        }
        return [before, after].compactMap(\.self).map { abs($0.position - note.position) }.min()
    }

    /// Whether a line can join a hit at a time with others: the last hit of the row leads to the next row.
    func isJoined(_ position: Double) -> Bool {
        contains(position) || measures.last?.contains(position) == true
    }

    /// Whether a hit belongs to the row and not only to its surroundings.
    func contains(_ position: Double) -> Bool {
        Timing.isInside(position, of: range)
    }
}
