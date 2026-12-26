import CoreGraphics
import Notation

/// The images of one row, drawn once so that a frame only has to move them.
nonisolated final class RowCanvas: Sendable {
    /// The space between the names and the first bar line, in points; a line there needs half its width.
    private static let gap: CGFloat = 4

    /// The row that the images show.
    let row: Row
    /// The picture of the row.
    let picture: any RowPicture
    /// The ground while no beat of the row plays.
    let ground: CGImage?
    /// The hits.
    let hits: CGImage?
    /// The width of the names to the left of the notes, in points.
    let namesWidth: CGFloat
    /// The number of pixels in a point.
    private let scale: CGFloat

    /// The place of the row in its own points.
    var bounds: CGRect { CGRect(x: 0, y: 0, width: row.width, height: row.height) }

    /// Draws a row.
    init(row: Row, style: NotationStyle, scale: CGFloat) {
        let drawing: any RowPicture = style.picture(of: row)
        let frame: CGRect = .init(x: 0, y: 0, width: row.width, height: row.height)
        self.row = row
        namesWidth = style.namesWidth - Self.gap
        picture = drawing
        self.scale = scale
        ground = MarkPainter.image(of: drawing.ground(during: nil), in: frame, scale: scale)
        hits = MarkPainter.image(of: drawing.hits(), in: frame, scale: scale)
    }

    /// Draws the ground around a beat while the beat plays.
    ///
    /// - Parameters:
    ///   - beat: The index of the beat.
    ///   - frame: The part of the row that changes with the beat, in points.
    /// - Returns: The image, or nothing if the frame is empty.
    func ground(during beat: Int, in frame: CGRect) -> CGImage? {
        MarkPainter.image(of: picture.ground(during: beat), in: frame, scale: scale)
    }
}
