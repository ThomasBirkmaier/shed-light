@testable import Notation

/// The whole stage at one moment, drawn the way the app layers it.
struct StagePicture {
    /// The rows that take turns on the stage.
    let layout: StageLayout
    /// The place where the row stands.
    let stage: Stage
    /// The style of the row.
    let style: NotationStyle
    /// The time that is played, in sixteenth notes from the start of the song.
    let position: Double

    /// The text of the picture as an SVG file.
    var text: String {
        var picture = VectorPicture(width: stage.width, height: stage.height)
        let index = layout.row(at: position)
        for row in layout.rows.dropFirst(index).prefix(1) {
            draw(row, top: (stage.height - row.height).half, in: &picture)
        }
        return picture.text
    }

    /// Draws one row, with the hits split at the playhead if the row is played.
    private func draw(_ row: Row, top: Double, in picture: inout VectorPicture) {
        let drawing = style.picture(of: row)
        let beat = drawing.beat(at: position)
        picture.draw(drawing.ground(during: beat), top: top, opacity: 1, visible: nil)
        guard beat != nil else {
            picture.draw(drawing.hits(), top: top, opacity: 1, visible: nil)
            return
        }
        let x = drawing.x(of: position)
        picture.draw(drawing.hits(), top: top, opacity: drawing.playedOpacity, visible: 0...x)
        picture.draw(drawing.hits(), top: top, opacity: 1, visible: x...max(x, stage.width))
        picture.draw(drawing.soundingHits(at: position), top: top, opacity: 1, visible: nil)
        picture.draw(drawing.playhead(at: position), top: top, opacity: 1, visible: nil)
    }
}
