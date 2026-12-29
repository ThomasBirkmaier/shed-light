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
        /// How far the sign of a sounding cymbal reaches beyond its usual place.
        static let cymbalGrowth: Double = 1.5
        /// The width of the line around a hit that rings on, and at most as a share of its width.
        static let frameWidth: Double = 1.6
        static let frameShare: Double = 0.3
    }

    /// The places of the row.
    let geometry: RowGeometry
    /// The signs of the accent cymbals, because a block could not tell which one is hit.
    private let signs: CymbalSigns

    /// Prepares the blocks of a row.
    init(geometry: RowGeometry) {
        self.geometry = geometry
        signs = CymbalSigns(geometry: geometry, anchor: .edge)
    }

    /// The color of a hit: all toms share one, and the others keep the one that they have in every style.
    static func tint(of lane: Lane) -> Tint {
        [.floorTom, .lowTom, .middleTom, .highTom].contains(lane) ? Palette.lowTom : lane.tint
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
            // A second hit of the same moment would leave the first one no room.
            let isNext = isLater && other.moment != note.moment
            return isNext && Self.isMetal(other.drum) == isMetal ? other.position : .infinity
        }
        return min(next.min() ?? .infinity, beatEnd(after: note.position)) - note.position
    }

    /// The block of a hit and, behind it, the time until the next one.
    func marks(of note: Note) -> [Mark] {
        let tint = Self.tint(of: Lane(note.drum))
        guard !note.drum.isAccent else {
            return [signs.sign(of: note).mark(tint: tint, growth: 0)]
        }
        let length = length(of: note)
        let box = place(of: note, length: min(1, length), growth: 0)
        let hit = note.drum.rings ? frame(in: box, tint: tint) : block(in: box, tint: tint)
        guard length > 1 + Timing.tolerance else {
            return [hit]
        }
        let rest = place(of: note, length: length, growth: 0)
        return [block(in: rest, tint: tint.opacity(Metrics.restOpacity)), hit]
    }

    /// The white block of a hit that sounds.
    func soundingMark(of note: Note) -> Mark {
        guard !note.drum.isAccent else {
            return signs.sign(of: note).mark(tint: Palette.hit, growth: Metrics.cymbalGrowth)
        }
        let length = min(1, length(of: note))
        return block(in: place(of: note, length: length, growth: Metrics.growth), tint: Palette.hit)
    }

    /// The end of the beat in which a hit lies, or of the next one for a hit that comes shortly before it.
    private func beatEnd(after position: Double) -> Double {
        let ends = geometry.row.measures.lazy.flatMap(\.beats).map(\.end)
        return ends.first { end in !Timing.isAtEnd(position, before: end) } ?? position + 1
    }

    /// The place of a block, which starts at the time of its hit.
    private func place(of note: Note, length: Double, growth: Double) -> Box {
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
        return Box(x: geometry.x(of: note.position), y: top, width: width, height: height)
    }

    /// A block with round corners.
    private func block(in box: Box, tint: Tint) -> Mark { .fill(.box(box, radius: radius(of: box)), tint) }

    /// The frame of a hit that rings on, which is empty inside.
    private func frame(in box: Box, tint: Tint) -> Mark {
        let line = min(Metrics.frameWidth, box.width * Metrics.frameShare)
        let inner = Box(
            x: box.x + line.half,
            y: box.y + line.half,
            width: box.width - line,
            height: box.height - line
        )
        return .stroke(.box(inner, radius: radius(of: inner)), tint, width: line)
    }

    /// The radius of the corners of a block, which gets smaller with the block.
    private func radius(of box: Box) -> Double {
        min(Metrics.radius, box.height / Metrics.radiusParts, box.width / Metrics.radiusParts)
    }
}
