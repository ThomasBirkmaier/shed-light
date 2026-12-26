import CoreGraphics
import Notation

/// The images of one row, drawn once so that a frame only has to move them.
nonisolated final class RowCanvas: Sendable {
    /// The row that the images show.
    let row: Row
    /// The picture of the row.
    let picture: any RowPicture
    /// The names of the drums.
    let names: CGImage?
    /// The ground while no beat of the row plays.
    let ground: CGImage?
    /// The hits.
    let hits: CGImage?
    /// The width of the names to the left of the notes, in points.
    let namesWidth: CGFloat
    /// How the images look.
    let look: Look

    /// The place of the row in its own points.
    var bounds: CGRect { CGRect(x: 0, y: 0, width: row.width, height: row.height) }

    /// Draws a row.
    init(row: Row, style: NotationStyle, look: Look) {
        let drawing: any RowPicture = style.picture(of: row)
        let frame: CGRect = .init(x: 0, y: 0, width: row.width, height: row.height)
        let left: CGRect = .init(x: 0, y: 0, width: style.namesWidth, height: row.height)
        self.row = row
        self.look = look
        namesWidth = style.namesWidth
        picture = drawing
        names = MarkPainter.image(of: drawing.names(), in: left, look: look)
        ground = MarkPainter.image(of: drawing.ground(during: nil), in: frame, look: look)
        hits = MarkPainter.image(of: drawing.hits(), in: frame, look: look)
    }

    /// Draws the ground around a beat while the beat plays.
    ///
    /// - Parameters:
    ///   - beat: The index of the beat.
    ///   - frame: The part of the row that changes with the beat, in points.
    /// - Returns: The image, or nothing if the frame is empty.
    func ground(during beat: Int, in frame: CGRect) -> CGImage? {
        MarkPainter.image(of: picture.ground(during: beat), in: frame, look: look)
    }
}
