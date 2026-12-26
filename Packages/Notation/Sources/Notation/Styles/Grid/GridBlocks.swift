/// The blocks of the hits in the style with a grid.
struct GridBlocks {
    /// The measures of the blocks, in points unless a comment says otherwise.
    private enum Metrics {
        /// The height of a block as a share of the height of its line.
        static let heightShare: Double = 0.7
        static let heights: ClosedRange<Double> = 9...28
        /// How much a sounding block grows.
        static let growth: Double = 5
        static let radius: Double = 3
        static let narrowest: Double = 2
        /// How many times the radius fits into the width of a narrow block.
        static let radiusParts: Double = 3
        /// The opacity of the time until the next hit.
        static let restOpacity: Double = 0.17
        /// The space after a block as a share of its time, and its largest width.
        static let gapShare: Double = 0.24
        static let largestGap: Double = 4
        /// The same at the end of a beat, so that the hits of a beat form a group.
        static let beatGapShare: Double = 0.34
        static let largestBeatGap: Double = 8
        static let cymbalSizes: ClosedRange<Double> = 13...20
    }

    /// The places of the row.
    let geometry: RowGeometry

    /// The color of a hit: one for the foot, one for the hands on the drums and one for the metal.
    static func tint(of lane: Lane) -> Tint {
        [.snare, .floorTom, .lowTom, .middleTom, .highTom].contains(lane) ? Palette.lowTom.tint : lane.tint
    }

    /// Whether a hit belongs to the voice of the metal.
    private static func isMetal(_ drum: Drum) -> Bool {
        !drum.isSkin && drum != .kick
    }

    /// The time until the next hit of the same voice, but never beyond the end of the beat, in sixteenth notes.
    ///
    /// The metal is one voice, the drums and the foot are the other one.
    func length(of note: Note) -> Double {
        let isMetal = Self.isMetal(note.drum)
        let next = geometry.row.notes.map { other -> Double in
            let isLater = other.position > note.position && !other.position.isTogether(with: note.position)
            return isLater && Self.isMetal(other.drum) == isMetal ? other.position : .infinity
        }
        return min(next.min() ?? .infinity, beatEnd(after: note.position)) - note.position
    }

    /// The block of a hit and, behind it, the time until the next one.
    func marks(of note: Note) -> [Mark] {
        let tint = Self.tint(of: Lane(note.drum))
        guard !note.drum.isAccent else {
            return [cymbal(note, growth: 0).mark(tint: tint, growth: 0)]
        }
        let length = length(of: note)
        let block = Mark.fill(block(of: note, length: min(1, length), growth: 0), tint)
        guard length > 1 + Timing.tolerance else {
            return [block]
        }
        return [
            .fill(self.block(of: note, length: length, growth: 0), tint.opacity(Metrics.restOpacity)), block
        ]
    }

    /// The white block of a hit that sounds.
    func soundingMark(of note: Note) -> Mark {
        guard !note.drum.isAccent else {
            return cymbal(note, growth: Metrics.growth).mark(tint: Palette.now.tint, growth: 0)
        }
        let length = min(1, length(of: note))
        return .fill(block(of: note, length: length, growth: Metrics.growth), Palette.now.tint)
    }

    /// The end of the beat in which a time lies.
    private func beatEnd(after position: Double) -> Double {
        let beat = geometry.row.beats.last { beat in beat.start <= position + Timing.tolerance }
        return beat?.end ?? geometry.row.range.upperBound
    }

    /// A block that starts at the time of its hit.
    private func block(of note: Note, length: Double, growth: Double) -> Outline {
        let lane = Lane(note.drum)
        let full = (geometry.height(of: lane) * Metrics.heightShare).clamped(to: Metrics.heights)
        let height = full * note.loudness.heightShare + growth
        let room = length * geometry.row.scale
        let endsBeat = note.position + length > beatEnd(after: note.position) - Timing.tolerance
        let gap =
            endsBeat
            ? min(Metrics.largestBeatGap, room * Metrics.beatGapShare)
            : min(Metrics.largestGap, room * Metrics.gapShare)
        let width = max(Metrics.narrowest, room - gap)
        let top = geometry.center(of: lane) - height.half
        let radius = min(Metrics.radius, height / Metrics.radiusParts, width / Metrics.radiusParts)
        let box = Box(x: geometry.x(of: note.position), y: top, width: width, height: height)
        return .box(box, radius: radius)
    }

    /// The sign of an accent cymbal, because a block could not tell which one is hit.
    private func cymbal(_ note: Note, growth: Double) -> CymbalSign {
        let height = (geometry.markHeight(of: .cymbals) + 1).clamped(to: Metrics.cymbalSizes) + growth
        let center = geometry.center(of: .cymbals)
        return CymbalSign(note, among: geometry.row.ownNotes, height: height, center: center)
            .moved(by: geometry.x(of: note.position))
    }
}
