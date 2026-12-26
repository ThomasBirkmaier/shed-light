@testable import Notation

/// The whole stage at one moment, drawn the way the app layers it.
struct StagePicture {
    /// The space between the names and the notes in points, as in the app.
    private static let nameGap: Double = 4

    /// The song.
    let song: TabSong
    /// The place where the notes stand.
    let stage: Stage
    /// The style of the notes.
    let style: NotationStyle
    /// The part of the song that the stage shows, in sixteenth notes from the start of the song.
    let window: Range<Double>
    /// The time that is played, in sixteenth notes from the start of the song.
    let position: Double
    /// Which hits the stage shows.
    var visibility: Visibility = .all
    /// The look of the screen.
    var appearance: Appearance = .dark
    /// The time that repeats, or nothing if the whole song does.
    var loop: Range<Double>?

    /// The width of a sixteenth note in points.
    private var scale: Double {
        StageView(of: song.noted, on: stage, style: style).room / (window.upperBound - window.lowerBound)
    }

    /// The text of the picture as an SVG file: first all grounds, then all hits, and at last what lies over them.
    var text: String {
        var picture = VectorPicture(width: stage.width, height: stage.height, appearance: appearance)
        let layout = song.layout(visibility: visibility, stage: stage, style: style, scale: scale)
        let rows = layout.rows[layout.rows(in: window)]
        let top = (stage.height - (rows.first?.height ?? 0)).half
        for row in rows {
            let drawing = style.picture(of: row)
            let corner = Point(x: x(of: row.range.lowerBound) - drawing.x(of: row.range.lowerBound), y: top)
            let own = (drawing.x(of: row.range.lowerBound) - 1)...(drawing.x(of: row.range.upperBound) - 1)
            let ground = drawing.ground(during: drawing.beat(at: position))
            picture.draw(ground, at: corner, opacity: 1, visible: own)
        }
        for row in rows {
            drawHits(of: row, top: top, in: &picture)
        }
        drawFrame(height: rows.first?.height ?? 0, top: top, in: &picture)
        if let row = rows.first {
            drawNames(of: row, top: top, in: &picture)
        }
        return picture.text
    }

    /// The distance of a time from the left edge of the stage.
    private func x(of time: Double) -> Double {
        style.margin + (time - window.lowerBound) * scale
    }

    /// Draws the hits of a row, split at the time that plays.
    private func drawHits(of row: Row, top: Double, in picture: inout VectorPicture) {
        let drawing = style.picture(of: row)
        let corner = Point(x: x(of: row.range.lowerBound) - drawing.x(of: row.range.lowerBound), y: top)
        let edge = drawing.x(of: position).clamped(to: 0...row.width)
        let parts = [
            (opacity: drawing.playedOpacity, range: 0...edge),
            (opacity: 1, range: edge...row.width)
        ]
        for part in parts where part.range.lowerBound < part.range.upperBound {
            picture.draw(drawing.hits(), at: corner, opacity: part.opacity, visible: part.range)
        }
        picture.draw(drawing.soundingHits(at: position), at: corner, opacity: 1, visible: nil)
    }

    /// Draws the line above the bars that repeat, the veils beside them and the stick.
    private func drawFrame(height: Double, top: Double, in picture: inout VectorPicture) {
        let left = style.namesWidth - Self.nameGap
        let frame = StageFrame(limits: left...stage.width, height: height)
        let bars = loop.map { time in x(of: time.lowerBound)..<x(of: time.upperBound) }
        let strip = frame.strip(from: style.margin)
        let marks = bars.map { bars in frame.veils(beside: bars) + strip + frame.line(over: bars) } ?? strip
        let corner = Point(x: 0, y: top)
        picture.draw(marks + frame.stick(atX: x(of: position)), at: corner, opacity: 1, visible: nil)
    }

    /// Draws the names of the drums over everything that leaves the stage at the left.
    private func drawNames(of row: Row, top: Double, in picture: inout VectorPicture) {
        let ground = Box(x: 0, y: 0, width: style.namesWidth - Self.nameGap, height: stage.height)
        picture.draw([.fill(.box(ground), Palette.stage)], at: Point(x: 0, y: 0), opacity: 1, visible: nil)
        let corner = Point(x: 0, y: top)
        picture.draw(style.picture(of: row).names(), at: corner, opacity: 1, visible: nil)
    }
}
