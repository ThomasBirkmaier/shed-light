import SwiftUI

/// The rings of a song on its cover; the busier the drum, the wider its ring.
nonisolated struct CoverShape: Shape {
    /// The measures as shares of the side of the cover.
    private enum Metrics {
        /// The inner edge of the first ring and the outer edge of the last one.
        static let inside: Double = 0.13
        static let outside: Double = 0.43
        /// The width of a ring where the drum hardly plays, and what a busy drum adds, as shares of its room.
        static let least: Double = 0.12
        static let growth: Double = 0.7
        /// The empty share of each step at both of its ends.
        static let gap: Double = 0.12
        /// The direction in which the song starts, and the whole way around, in degrees.
        static let top: Double = -90
        static let turn: Double = 360
        /// The middle of the room of a ring.
        static let middle: Double = 0.5
    }

    /// The song.
    let cover: SongCover

    func path(in rect: CGRect) -> Path {
        let side: Double = min(rect.width, rect.height)
        let room: Double = (Metrics.outside - Metrics.inside) / Double(cover.rings.count)
        var path: Path = .init()
        for (index, ring) in cover.rings.enumerated() {
            let middle: Double = Metrics.inside + (Double(index) + Metrics.middle) * room
            for (step, strength) in ring.enumerated() where strength > 0 {
                let reach: Double = room * (Metrics.least + Metrics.growth * strength).half
                path.addPath(
                    piece(
                        at: Double(step) / Double(ring.count),
                        length: 1 / Double(ring.count),
                        between: (middle - reach) * side,
                        and: (middle + reach) * side,
                        around: CGPoint(x: rect.midX, y: rect.midY)
                    )
                )
            }
        }
        return path
    }

    /// Draws one step of a ring; the way around starts at the top.
    private func piece(
        at start: Double,
        length: Double,
        between inside: Double,
        and outside: Double,
        around center: CGPoint
    ) -> Path {
        let first: Angle = angle(at: start + length * Metrics.gap)
        let last: Angle = angle(at: start + length * (1 - Metrics.gap))
        var path: Path = .init()
        path.addArc(center: center, radius: outside, startAngle: first, endAngle: last, clockwise: false)
        path.addArc(center: center, radius: inside, startAngle: last, endAngle: first, clockwise: true)
        path.closeSubpath()
        return path
    }

    /// The direction from the center to a place on the way around the disc.
    private func angle(at share: Double) -> Angle { .degrees(Metrics.top + share * Metrics.turn) }
}
