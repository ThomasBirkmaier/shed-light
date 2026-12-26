/// The captions in the bars whose hits are hidden, which look the same in every style.
struct RowCaptions {
    /// The measures of a caption, in points unless a comment says otherwise.
    private enum Metrics {
        /// The space between the ground of a caption and the edges of its bar.
        static let inset: Double = 3
        static let radius: Double = 8
        /// How much of the color of a caption its ground takes, so that the text stays readable.
        static let groundOpacity: Double = 0.45
        /// The space between the edge of the ground and the text.
        static let textInset: Double = 10
        static let textSizes: ClosedRange<Double> = 14...34
        /// The width of a letter as a share of the size of the text, with some room for wide letters.
        static let letterShare: Double = 0.46
        /// How far the baseline lies below the middle of a text, as a share of its size.
        static let baselineShare: Double = 0.34
        /// What takes the place of the letters that have no room.
        static let ellipsis: Character = "…"
    }

    /// The places of the row.
    let geometry: RowGeometry

    /// The captions in the order of their time.
    var marks: [Mark] {
        geometry.row.captionedMeasures.flatMap { measure in
            measure.caption.map { caption in marks(for: caption, in: measure) } ?? []
        }
    }

    /// The ground and the text of a caption.
    private func marks(for caption: Caption, in measure: Measure) -> [Mark] {
        let row = geometry.row
        let start = geometry.x(of: max(measure.start, row.range.lowerBound)) + Metrics.inset
        let end = geometry.x(of: min(measure.end, row.range.upperBound)) - Metrics.inset
        let top = RowGeometry.headHeight + Metrics.inset
        guard start < end, top < row.height else {
            return []
        }
        let box = Box(x: start, y: top, width: end - start, height: row.height - top)
        let ground = Mark.fill(
            .box(box, radius: Metrics.radius),
            caption.tint.opacity(Metrics.groundOpacity)
        )
        return [ground] + label(caption.text, in: box)
    }

    /// The text of a caption, small enough for its ground, or nothing if not even a letter has room.
    private func label(_ text: String, in box: Box) -> [Mark] {
        let room = max(0, box.width - Metrics.textInset - Metrics.textInset)
        let size = (room / Double(max(text.count, 1)) / Metrics.letterShare).clamped(to: Metrics.textSizes)
        let count = Int(room / size / Metrics.letterShare + Timing.tolerance)
        guard count > 0 else {
            return []
        }
        let shown = text.count > count ? String(text.prefix(count - 1)) + String(Metrics.ellipsis) : text
        let baseline = box.y + box.height.half + size * Metrics.baselineShare
        return [
            .label(
                Label(
                    text: shown,
                    origin: Point(x: box.x + Metrics.textInset, y: baseline),
                    size: size,
                    weight: .black,
                    tint: Palette.barNumber.tint
                )
            )
        ]
    }
}
