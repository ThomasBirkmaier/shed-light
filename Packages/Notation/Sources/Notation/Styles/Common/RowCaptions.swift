/// The captions in the bars whose hits are hidden, which look the same in every style.
struct RowCaptions {
    /// The measures of a caption, in points.
    private enum Metrics {
        /// The space between the ground of a caption and the edges of its bar.
        static let inset: Double = 3
        static let radius: Double = 8
        /// The space between the edge of the ground and the text.
        static let textInset: Double = 10
        static let textSizes: ClosedRange<Double> = 12...22
        /// How far the baseline lies below the middle of a text, as a share of its size.
        static let baselineShare: Double = 0.34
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
    private func marks(for caption: String, in measure: Measure) -> [Mark] {
        let row = geometry.row
        let start = geometry.x(of: max(measure.start, row.range.lowerBound)) + Metrics.inset
        let end = geometry.x(of: min(measure.end, row.range.upperBound)) - Metrics.inset
        let top = RowGeometry.headHeight + Metrics.inset
        guard start < end, top < row.height else {
            return []
        }
        let box = Box(x: start, y: top, width: end - start, height: row.height - top)
        let ground = Mark.fill(.box(box, radius: Metrics.radius), Palette.panel)
        return [ground] + label(caption, in: box)
    }

    /// The text of a caption, small enough for its ground, or nothing if not even a letter has room.
    private func label(_ text: String, in box: Box) -> [Mark] {
        let room = box.width - Metrics.textInset - Metrics.textInset
        let size = Label.size(of: text, in: room).clamped(to: Metrics.textSizes)
        guard let shown = Label.shorten(text, size: size, to: room) else {
            return []
        }
        let baseline = box.y + box.height.half + size * Metrics.baselineShare
        return [
            .label(
                Label(
                    text: shown,
                    origin: Point(x: box.x + Metrics.textInset, y: baseline),
                    size: size,
                    weight: .semibold,
                    tint: Palette.ink
                )
            )
        ]
    }
}
