import Notation

/// Everything that decides how the images of the notes look.
nonisolated struct NotesPlan: Sendable {
    /// The song.
    let song: NotedSong
    /// Which notes the stage shows.
    let visibility: Visibility
    /// The way in which the notes are drawn.
    let style: NotationStyle
    /// The place where the notes stand.
    let stage: Stage
    /// How the images look.
    let look: Look

    /// Draws some rows of the song.
    ///
    /// - Parameters:
    ///   - scale: The width of a sixteenth note in points.
    ///   - range: The part of the song that has to be drawn, in sixteenth notes from the start of the song.
    /// - Returns: All rows of the song and the images of those in the range, by their indices.
    func draw(scale: Double, range: Range<Double>) -> (layout: StageLayout, canvases: [Int: RowCanvas]) {
        let layout: StageLayout = .init(
            song: song,
            visibility: visibility,
            stage: stage,
            style: style,
            scale: scale
        )
        let canvases: [(Int, RowCanvas)] = layout.rows(in: range).map { index in
            (index, canvas(of: layout.rows[index]))
        }
        return (layout, Dictionary(uniqueKeysWithValues: canvases))
    }

    /// Draws a row.
    func canvas(of row: Row) -> RowCanvas {
        RowCanvas(row: row, style: style, look: look)
    }

    /// Draws some rows of the song away from the main thread.
    @concurrent
    func drawAside(
        scale: Double,
        range: Range<Double>
    ) async -> (layout: StageLayout, canvases: [Int: RowCanvas]) {
        draw(scale: scale, range: range)
    }

    /// Draws a row away from the main thread.
    @concurrent
    func canvasAside(of row: Row) async -> RowCanvas {
        canvas(of: row)
    }
}
