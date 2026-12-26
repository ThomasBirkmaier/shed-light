import Notation
import QuartzCore

/// The notes of a song in one size, cut into tiles that are drawn shortly before they come into view.
final class NotesSheet {
    /// The grounds of all tiles.
    let groundLayer: CALayer = .init()
    /// The hits of all tiles.
    let hitsLayer: CALayer = .init()
    /// The width of a sixteenth note in points for which the images are drawn.
    let scale: Double

    /// Draws the tiles.
    private let plan: NotesPlan
    /// The rows of the song.
    private let layout: StageLayout
    /// The tiles that are drawn, by their index.
    private var tiles: [Int: NotesTile] = [:]
    /// The tiles that are drawn or still in work, by their index.
    private var ordered: Set<Int> = []

    /// The height of the notes in points.
    var height: Double { layout.rows.first?.height ?? 0 }

    /// The images of some bars, which also have the names of the drums, or nothing without a bar.
    var canvas: RowCanvas? { tiles.values.first?.canvas }

    /// Makes a sheet of rows that are already drawn.
    ///
    /// - Parameters:
    ///   - plan: Draws the tiles.
    ///   - layout: The rows of the song.
    ///   - canvases: The images of some rows, by their indices.
    init(plan: NotesPlan, layout: StageLayout, canvases: [Int: RowCanvas]) {
        self.plan = plan
        self.layout = layout
        scale = layout.scale
        CATransaction.withoutAnimation {
            for (index, image): (Int, RowCanvas) in canvases {
                add(image, at: index)
            }
        }
    }

    /// Draws a part of the song in advance and forgets all others.
    ///
    /// Without a transaction of its own, each tile that comes or goes would fade the whole sheet over into itself, so
    /// that moving notes show twice.
    ///
    /// - Parameters:
    ///   - visible: The part that is in view, which is drawn at once, in sixteenth notes from the start of the song.
    ///   - near: The parts that may come into view next.
    func keep(_ visible: Range<Double>, near: [Range<Double>]) {
        let shown: Range<Int> = layout.rows(in: visible)
        let kept: Set<Int> = near.reduce(into: Set(shown)) { rows, part in
            rows.formUnion(layout.rows(in: part))
        }
        CATransaction.withoutAnimation {
            for index: Int in shown where tiles[index] == nil {
                add(plan.canvas(of: layout.rows[index]), at: index)
            }
            for (index, tile): (Int, NotesTile) in tiles where !kept.contains(index) {
                tile.remove()
                tiles[index] = nil
            }
        }
        for index: Int in kept.subtracting(ordered) {
            order(index)
        }
        ordered = kept
    }

    /// Moves the tiles.
    ///
    /// - Parameters:
    ///   - camera: The view of the song.
    ///   - top: The upper edge of the notes on the stage.
    ///   - position: The time that plays, or nothing if it is out of view.
    ///   - isSounding: Whether the song sounds.
    func show(through camera: NotesCamera, top: Double, position: Double?, isSounding: Bool) {
        let stretch: Double = camera.scale / scale
        for tile: NotesTile in tiles.values {
            tile.place(atX: camera.x(of: tile.canvas.row.range.lowerBound), y: top, stretch: stretch)
            tile.show(position, isSounding: isSounding)
        }
    }

    /// Takes the sheet off the stage.
    func remove() {
        groundLayer.removeFromSuperlayer()
        hitsLayer.removeFromSuperlayer()
    }

    /// Draws a tile away from the main thread.
    private func order(_ index: Int) {
        let row: Row = layout.rows[index]
        Task { [weak self, plan] in
            let image: RowCanvas = await plan.canvasAside(of: row)
            guard let self, ordered.contains(index), tiles[index] == nil else {
                return
            }
            CATransaction.withoutAnimation { add(image, at: index) }
        }
    }

    /// Puts a tile on the sheet.
    private func add(_ canvas: RowCanvas, at index: Int) {
        let tile: NotesTile = .init(canvas)
        tiles[index] = tile
        ordered.insert(index)
        groundLayer.addSublayer(tile.ground)
        hitsLayer.addSublayer(tile.hits)
    }
}
