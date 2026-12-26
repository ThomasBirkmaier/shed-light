/// A song in miniature: the same lines, shapes and colors as in the notes, only smaller.
///
/// So a drummer who sees a figure in the notes finds it here at once. Only a long chain of fast kicks keeps its full
/// color, because it would look weaker than a slow beat in this size.
public struct Miniature: Equatable, Sendable {
    /// A hit that the hands play on a skin.
    private struct HandHit: Equatable {
        /// The line of the drum.
        let lane: Lane
        /// The time from the start of the song in sixteenth notes.
        let position: Double
        /// The time until the next hit on the line in sixteenth notes.
        let step: Double
    }

    /// A hit with everything that decides how it looks.
    private struct Hit: Equatable {
        /// The drum.
        let drum: Drum
        /// The line of the drum.
        let lane: Lane
        /// The time from the start of the song in sixteenth notes.
        let position: Double
        /// The time until the next hit on the line in sixteenth notes.
        let step: Double
        /// The height of the mark as a share of the full one.
        let share: Double
        /// The color of the mark.
        let tint: Tint
        /// The hit on another drum from which the hands come, or nothing if they do not come straight from one.
        let origin: HandHit?
    }

    /// A bar with everything that it shows.
    private struct Bar: Equatable {
        /// The time of the bar in sixteenth notes from the start of the song.
        let range: Range<Double>
        /// The hits in the order of their time.
        let hits: [Hit]
        /// The parts of the bar in which a fill plays.
        let fills: [Range<Double>]
    }

    /// The places and sizes for a height of the picture.
    private struct Sizes {
        /// The height of the line of a drum.
        let unit: Double
        /// The middle of each line from the top.
        let centers: [Lane: Double]
        /// The width of a sixteenth note.
        let step: Double
        /// The place of a time, given in sixteenth notes from the start of the song.
        let place: (Double) -> Double

        /// The space that separates two marks.
        var gap: Double { min(Metrics.largestGap, step * Metrics.gapShare) }

        /// The left edge of the mark for a hit.
        func x(of position: Double) -> Double { place(position) + gap.half }

        /// The width that a mark has until the next one.
        func room(for time: Double) -> Double {
            max(Metrics.narrowestMark, time * step - gap)
        }
    }

    /// The measures of the picture in points unless a comment says otherwise.
    private enum Metrics {
        /// The sizes of the marks as shares of the height of a line.
        static let drumShare: Double = 0.7
        static let dotShare: Double = 0.27
        static let cymbalShare: Double = 0.56
        /// The width of a single mark as a share of its height.
        static let singleShare: Double = 0.85
        /// The size of a diamond as a share of that of a dot.
        static let diamondShare: Double = 1.2
        /// The part of the time until the next hit that a dot covers.
        static let dotRoomShare: Double = 0.84
        /// The part of a sixteenth note that separates two marks, and the largest space between them.
        static let gapShare: Double = 0.22
        static let largestGap: Double = 0.6
        static let narrowestMark: Double = 0.5
        static let narrowestCymbal: Double = 1.2
        /// The width from which a mark has round corners, their radius, and how often it fits into the width.
        static let roundWidth: Double = 1.8
        static let radius: Double = 1.2
        static let radiusParts: Double = 3
        /// The width of a sixteenth note from which the ways of the hands show.
        static let wayStep: Double = 0.8
        static let wayWidth: Double = 0.5
        static let wayOpacity: Double = 0.45
        static let lineWidth: Double = 1
    }

    /// The longest time in sixteenth notes that a hit lasts.
    private static let longestStep: Double = 99

    /// The bars of the song.
    private let bars: [Bar]
    /// The lines of the drums that the song uses, from the bottom to the top.
    private let lanes: [Lane]

    /// Collects the hits of all bars of a song.
    ///
    /// - Parameters:
    ///   - measures: The bars.
    ///   - score: The hits of the song.
    ///   - fills: The times of the fills of the song.
    public init(measures: [Measure], score: Score, fills: [Range<Double>]) {
        let used = Set(score.notes.map { Lane($0.drum) })
        lanes = Lane.upwards.filter(used.contains)
        let hits = Self.hits(of: score)
        bars = measures.map { measure in
            let range = measure.range
            return Bar(
                range: range,
                hits: Array(hits[score.notes(in: range).indices]),
                fills: fills.filter { Timing.overlap($0, range) }.map { $0.clamped(to: range) }
            )
        }
    }

    /// Finds out how each hit of a song looks.
    private static func hits(of score: Score) -> [Hit] {
        let steps = steps(of: score.notes)
        var lastHand: HandHit?
        return zip(score.notes, steps).map { note, step in
            let lane = Lane(note.drum)
            let isEven = lane.isQuiet || lane == .cymbals
            let origin = lastHand.flatMap { hand in
                // The hits around both of them reach a little further than the time between them.
                let near = score.notes(in: hand.position - 1..<note.position + 1)
                let isWay =
                    note.drum.isSkin && hand.lane != lane
                    && BlocksHandLines.isWay(from: hand.position, to: note.position, among: near)
                return isWay ? hand : nil
            }
            if note.drum.isSkin {
                lastHand = HandHit(lane: lane, position: note.position, step: step)
            }
            return Hit(
                drum: note.drum,
                lane: lane,
                position: note.position,
                step: step,
                share: isEven ? 1 : note.loudness.heightShare,
                tint: lane.tint,
                origin: origin
            )
        }
    }

    /// Finds the time from each hit to the next one on the same line in sixteenth notes.
    private static func steps(of notes: [Note]) -> [Double] {
        var following: [Lane: (position: Double, step: Double)] = [:]
        let steps = notes.reversed().map { note in
            let lane = Lane(note.drum)
            let next = following[lane]
            // Two cymbals that sound together have the same room.
            let isPair = next.map { $0.position.isTogether(with: note.position) } ?? false
            let time = isPair ? next?.step ?? 0 : (next?.position ?? .infinity) - note.position
            let step = min(time, longestStep)
            following[lane] = (note.position, step)
            return step
        }
        return steps.reversed()
    }

    /// Draws the ground of some bars side by side: the fields of the fills and thin lines.
    ///
    /// - Parameters:
    ///   - range: The indices of the bars; those that the song does not have are left out.
    ///   - step: The width of a sixteenth note.
    ///   - height: The height of the picture.
    ///   - hasLines: Whether each bar gets a thin line.
    ///   - isInLoop: Whether the bars stand on the light ground of a loop.
    /// - Returns: The marks, from the start of the first bar on.
    public func ground(
        ofBars range: Range<Int>,
        step: Double,
        height: Double,
        hasLines: Bool,
        isInLoop: Bool
    ) -> [Mark] {
        let shown = bars[range.clamped(to: bars.indices)]
        let start = shown.first?.range.lowerBound ?? 0
        let fields = shown.flatMap { bar in
            bar.fills.map { fill in
                let box = Box(
                    x: (fill.lowerBound - start) * step,
                    y: 0,
                    width: (fill.upperBound - fill.lowerBound) * step,
                    height: height
                )
                return Mark.fill(.box(box), isInLoop ? Palette.panel : Palette.fillField)
            }
        }
        let lines = hasLines ? shown.map(\.range.lowerBound) + shown.suffix(1).map(\.range.upperBound) : []
        return fields
            + lines.map { time in
                let x = (time - start) * step - Metrics.lineWidth.half
                let line = Box(x: x, y: 0, width: Metrics.lineWidth, height: height)
                return .fill(.box(line), Palette.measureLine)
            }
    }

    /// Draws the hits of some bars side by side.
    ///
    /// - Parameters:
    ///   - range: The indices of the bars; those that the song does not have are left out.
    ///   - step: The width of a sixteenth note.
    ///   - height: The height of the picture.
    /// - Returns: The marks for a transparent ground, from the start of the first bar on.
    public func hits(ofBars range: Range<Int>, step: Double, height: Double) -> [Mark] {
        let shown = bars[range.clamped(to: bars.indices)]
        let start = shown.first?.range.lowerBound ?? 0
        return hits(of: shown, step: step, height: height) { position in (position - start) * step }
    }

    /// Draws the hits of a bar where they sound, so that they fit to a picture of the sound.
    ///
    /// - Parameters:
    ///   - index: The index of the bar; one that the song does not have is empty.
    ///   - height: The height of the picture.
    ///   - place: Returns the place of a time, given in sixteenth notes from the start of the song.
    /// - Returns: The marks for a transparent ground.
    public func hits(ofBar index: Int, height: Double, place: @escaping (Double) -> Double) -> [Mark] {
        guard bars.indices.contains(index) else {
            return []
        }
        let range = bars[index].range
        let step = (place(range.upperBound) - place(range.lowerBound)) / (range.upperBound - range.lowerBound)
        return hits(of: bars[index...index], step: step, height: height, place: place)
    }

    /// Draws the hits of some bars.
    ///
    /// - Parameters:
    ///   - shown: The bars.
    ///   - step: The width of a sixteenth note.
    ///   - height: The height of the picture.
    ///   - place: Returns the place of a time, given in sixteenth notes from the start of the song.
    /// - Returns: The marks.
    private func hits(
        of shown: ArraySlice<Bar>,
        step: Double,
        height: Double,
        place: @escaping (Double) -> Double
    ) -> [Mark] {
        let unit = height / max(1, lanes.map(\.weight).reduce(0, +))
        var bottom = height
        let centers = lanes.map { lane in
            defer { bottom -= lane.weight * unit }
            return (lane, bottom - (lane.weight * unit).half)
        }
        let sizes = Sizes(
            unit: unit,
            centers: Dictionary(uniqueKeysWithValues: centers),
            step: step,
            place: place
        )
        return shown.flatMap { bar in
            bar.hits.map { mark(of: $0, sizes: sizes) }
                + (step > Metrics.wayStep ? bar.hits.compactMap { way(to: $0, sizes: sizes) } : [])
        }
    }

    /// Draws a hit.
    private func mark(of hit: Hit, sizes: Sizes) -> Mark {
        let left = sizes.x(of: hit.position)
        let center = sizes.centers[hit.lane] ?? 0
        let room = sizes.room(for: hit.step)
        if hit.lane == .cymbals {
            let height = sizes.unit * Metrics.cymbalShare
            let width = min(height * CymbalSign.widthShare, max(Metrics.narrowestCymbal, room))
            let box = Box(x: left, y: center - height.half, width: width, height: height)
            return CymbalSign.miniature(of: hit.drum, in: box, tint: hit.tint)
        }
        guard hit.lane.isQuiet else {
            let height = sizes.unit * Metrics.drumShare * hit.share
            let width = width(before: hit.step, sizes: sizes)
            let box = Box(x: left, y: center - height.half, width: width, height: height)
            let radius = width > Metrics.roundWidth ? min(Metrics.radius, width / Metrics.radiusParts) : 0
            return .fill(.box(box, radius: radius), hit.tint)
        }
        let height = sizes.unit * Metrics.dotShare
        let width = min(height, room * Metrics.dotRoomShare)
        guard hit.lane == .ride else {
            let box = Box(x: left, y: center - height.half, width: width, height: height)
            return .fill(.ellipse(box), hit.tint)
        }
        let reach = (width * Metrics.diamondShare).half
        let rise = (height * Metrics.diamondShare).half
        let corners = [
            Point(x: left, y: center),
            Point(x: left + reach, y: center - rise),
            Point(x: left + reach + reach, y: center),
            Point(x: left + reach, y: center + rise)
        ]
        return .fill(.line(corners, isClosed: true), hit.tint)
    }

    /// The width of the mark for a hit on a drum: as in the notes, fast hits stand close together.
    ///
    /// - Parameters:
    ///   - step: The time until the next hit on the line in sixteenth notes.
    ///   - sizes: The sizes of the picture.
    /// - Returns: The width.
    private func width(before step: Double, sizes: Sizes) -> Double {
        let room = sizes.room(for: step)
        let single = sizes.unit * Metrics.drumShare * Metrics.singleShare
        return min(step <= BlocksFigure.longestBlockStep ? room : min(room, single), sizes.unit)
    }

    /// Draws the thin line along which the hands come to a hit, if they come from another drum.
    private func way(to hit: Hit, sizes: Sizes) -> Mark? {
        guard let origin = hit.origin, let start = sizes.centers[origin.lane],
            let end = sizes.centers[hit.lane]
        else {
            return nil
        }
        let width = width(before: origin.step, sizes: sizes)
        let course = [
            Point(x: sizes.x(of: origin.position) + width, y: start),
            Point(x: sizes.x(of: hit.position), y: end)
        ]
        let tint = Palette.snare.opacity(Metrics.wayOpacity)
        return .stroke(.line(course, isClosed: false), tint, width: Metrics.wayWidth)
    }
}
