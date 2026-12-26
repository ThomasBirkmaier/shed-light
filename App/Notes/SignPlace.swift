import CoreGraphics
import Notation

/// The place of the sign behind the notes: in the middle of them, below the names of the sections.
struct SignPlace: Equatable {
    /// The size of the sign as a share of the shorter side of the notes.
    private static let share: Double = 0.22
    /// The same on an iPhone on its side, where the notes are low.
    private static let wideShare: Double = 0.3

    /// The middle of the sign.
    let center: CGPoint
    /// The size of the sign in points; its parts are multiples of it.
    let size: Double

    /// Finds the place.
    ///
    /// - Parameters:
    ///   - left: The place where the notes start beside the names of the drums.
    ///   - top: The upper edge of the notes.
    ///   - height: The height of the notes.
    ///   - stage: The place where the notes stand.
    init(from left: Double, top: Double, height: Double, on stage: Stage) {
        let width: Double = max(0, stage.width - left)
        let rows: Double = max(0, height - StageFrame.headHeight)
        center = CGPoint(x: left + width.half, y: top + StageFrame.headHeight + rows.half)
        size = min(width, rows) * (stage.isWide ? Self.wideShare : Self.share)
    }
}
