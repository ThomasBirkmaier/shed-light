/// The stems and the beams in the style of a printed score.
struct ScoreBeams {
    /// The measures of the lines, in points unless a comment says otherwise.
    private enum Metrics {
        static let stemWidth: Double = 2
        static let beamWidth: Double = 4
        /// The distance from the highest head of a beat to its beam.
        static let stemLength: Double = 7
        /// The space between a stem and the sign of a cymbal.
        static let signSpace: Double = 2
        static let opacity: Double = 0.42
        /// The number of hits in a beat above which the beat has two beams, one after the other.
        static let longestBeam: Int = 4
        /// The number of parts of such a beat.
        static let parts: Int = 2
    }

    /// The hits of the hands within a beat or within half of one.
    private struct Group {
        /// The hits in the order of their time.
        let notes: [Note]
        /// The times of the hits, each of them once.
        let moments: [Double]

        /// Describes a group.
        init(_ notes: [Note]) {
            self.notes = notes
            moments = notes.reduce(into: []) { moments, note in
                if moments.last?.isTogether(with: note.position) != true {
                    moments.append(note.position)
                }
            }
        }
    }

    /// The places of the row.
    let geometry: RowGeometry
    /// The heads of the hits, between which the stems run.
    let heads: ScoreHeads

    /// The lines in the order of their time, first those of the foot.
    var marks: [Mark] {
        let own = geometry.row.ownNotes
        let kicks = groups(of: own.filter { $0.drum == .kick })
        let hands = groups(of: own.filter { $0.drum != .kick })
        return kicks.compactMap(rail) + hands.flatMap(lines)
    }

    /// Splits hits into the groups that share a beam.
    private func groups(of notes: [Note]) -> [Group] {
        geometry.row.beats.flatMap { beat -> [Group] in
            let start = Timing.place(of: beat.start)
            let first = notes.partitioningIndex { Timing.place(of: $0.position) >= start }
            let whole = Group(Array(notes[first...].prefix { beat.holds($0.position) }))
            guard whole.moments.count > Metrics.longestBeam else {
                return whole.notes.isEmpty ? [] : [whole]
            }
            let middle = Timing.place(of: beat.start + beat.length / Double(Metrics.parts))
            let second = whole.notes.partitioningIndex { Timing.place(of: $0.position) >= middle }
            let halves = [whole.notes[..<second], whole.notes[second...]]
            return halves.filter { !$0.isEmpty }.map { half in Group(Array(half)) }
        }
    }

    /// The line that joins the kicks of a beat.
    private func rail(of group: Group) -> Mark? {
        guard let first = group.moments.first, let last = group.moments.last, first < last else {
            return nil
        }
        let line = Box(
            x: geometry.x(of: first),
            y: geometry.center(of: .kick) - Metrics.beamWidth.half,
            width: geometry.x(of: last) - geometry.x(of: first),
            height: Metrics.beamWidth
        )
        return .fill(.box(line), Palette.kick.opacity(Metrics.opacity))
    }

    /// The beam of a group and the stem of each of its times.
    private func lines(of group: Group) -> [Mark] {
        let tops = group.notes.map { note in
            (y: geometry.center(of: Lane(note.drum)) - heads.reach(of: note), tint: Lane(note.drum).tint)
        }
        guard
            let top = tops.min(by: { $0.y < $1.y }),
            let first = group.moments.first,
            let last = group.moments.last
        else {
            return []
        }
        let tint = top.tint.opacity(Metrics.opacity)
        // The numbers of the beats stay free, so the stems of the highest line can be shorter.
        let beam = max(RowGeometry.headHeight, top.y - Metrics.stemLength - Metrics.beamWidth)
        let start = group.moments.count > 1 ? beam + Metrics.beamWidth : nil
        let stems = group.moments.flatMap { moment in stem(at: moment, from: start, tint: tint) }
        guard start != nil else {
            return stems
        }
        let line = Box(
            x: geometry.x(of: first) - Metrics.stemWidth.half,
            y: beam,
            width: geometry.x(of: last) - geometry.x(of: first) + Metrics.stemWidth,
            height: Metrics.beamWidth
        )
        return [.fill(.box(line), tint)] + stems
    }

    /// The stem that joins everything that is hit at one time; it leaves the heads free.
    ///
    /// - Parameters:
    ///   - moment: The time in sixteenth notes from the start of the song.
    ///   - start: The lower edge of the beam, or nothing if the hits have none.
    ///   - tint: The color of the stem.
    /// - Returns: The parts of the stem from the top to the bottom.
    private func stem(at moment: Double, from start: Double?, tint: Tint) -> [Mark] {
        let near = geometry.row.notes.between(moment - 1, moment + 1)
        let notes = near.filter { $0.position.isTogether(with: moment) && geometry.row.contains($0.position) }
        let stops = notes.map { note in
            let center = geometry.center(of: Lane(note.drum))
            let space = note.drum.isSkin || note.drum == .kick ? 0 : Metrics.signSpace
            return (center - heads.reach(of: note) - space)...(center + heads.reach(of: note) + space)
        }
        .sorted { $0.lowerBound < $1.lowerBound }
        let starts = [start].compactMap(\.self) + stops.map(\.upperBound)
        let ends = start == nil ? Array(stops.dropFirst()) : stops
        return zip(starts, ends).filter { $0 < $1.lowerBound }.map { upper, stop in
            let part = Box(
                x: geometry.x(of: moment) - Metrics.stemWidth.half,
                y: upper,
                width: Metrics.stemWidth,
                height: stop.lowerBound - upper
            )
            return .fill(.box(part), tint)
        }
    }
}
