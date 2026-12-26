/// The line that follows the hands from hit to hit.
struct HandPathLine {
    /// The measures of the line, in points unless a comment says otherwise.
    private enum Metrics {
        static let width: Double = 4.5
        /// The longest time in sixteenth notes in which the hands are still on their way.
        static let longestWay: Double = 2.02
        /// How far around two hits a cymbal cuts the line between them, in sixteenth notes.
        static let cymbalReach: Double = 0.02
    }

    /// All drums with a skin that are hit at the same time.
    private struct Moment {
        /// The time in sixteenth notes from the start of the song.
        let position: Double
        /// The heights of the drums, from the top of the row.
        let heights: [Double]
    }

    /// The places of the row.
    let geometry: RowGeometry

    /// The line in the order of its time.
    ///
    /// It runs only while both hands stay on the drums: no rest and no cymbal lies between two hits.
    var marks: [Mark] {
        let stops = moments
        let own = stops.filter { geometry.row.contains($0.position) }
        let pairs = own.filter { $0.heights.count > 1 }.map { moment in
            let x = geometry.x(of: moment.position)
            return Outline.line(moment.heights.map { y in Point(x: x, y: y) }, isClosed: false)
        }
        // The last hit of a running row leads to the first one of the next row.
        let ways = zip(own, stops.dropFirst()).filter(isJoined).compactMap(way)
        return (pairs + ways).map { outline in .stroke(outline, Palette.handPath, width: Metrics.width) }
    }

    /// The hits of the hands on the snare and the toms, in the order of their time.
    private var moments: [Moment] {
        let hits = geometry.row.notes.filter { $0.drum.isSkin && geometry.row.isJoined($0.position) }
        return hits.reduce(into: []) { moments, hit in
            let height = geometry.center(of: Lane(hit.drum))
            if let last = moments.last, last.position.isTogether(with: hit.position) {
                moments[moments.count - 1] = Moment(position: last.position, heights: last.heights + [height])
            } else {
                moments.append(Moment(position: hit.position, heights: [height]))
            }
        }
    }

    /// Whether the hands go from one moment to the next without a rest and without a cymbal.
    private func isJoined(_ moment: Moment, _ next: Moment) -> Bool {
        let time = (moment.position - Metrics.cymbalReach)...(next.position + Metrics.cymbalReach)
        return next.position - moment.position <= Metrics.longestWay
            && !geometry.row.notes.contains { note in
                !note.drum.isSkin && note.drum != .kick && time.contains(note.position)
            }
    }

    /// The shortest way from the drums of one moment to those of the next.
    private func way(from moment: Moment, to next: Moment) -> Outline? {
        let ways = moment.heights.flatMap { start in next.heights.map { end in (start: start, end: end) } }
        return ways.min { abs($0.start - $0.end) < abs($1.start - $1.end) }.map { way in
            .wave([
                Point(x: geometry.x(of: moment.position), y: way.start),
                Point(x: geometry.x(of: next.position), y: way.end)
            ])
        }
    }
}
