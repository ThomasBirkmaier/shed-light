/// A row with a line for each drum, over a ground with the beats and the names of the drums.
///
/// Every style of this kind has its drums and its numbers at the same places, so a drummer who changes the style
/// only has to read other marks.
protocol LanePicture: RowPicture {
    /// The places of the row.
    var geometry: RowGeometry { get }
    /// The ground of the row.
    var ground: RowGround { get }
    /// The hits of the row in the look of the style.
    var strokes: [Mark] { get }
}

extension LanePicture {
    func ground(during beat: Int?) -> [Mark] {
        ground.marks(playedBeat: beat)
    }

    func names() -> [Mark] {
        ground.names
    }

    func hits() -> [Mark] {
        RowCaptions(geometry: geometry).marks + strokes
    }

    func beat(at position: Double) -> Int? {
        ground.beats.firstIndex { $0.contains(position) }
    }

    func frame(ofBeat beat: Int) -> Box? {
        guard ground.beats.indices.contains(beat) else {
            return nil
        }
        let time = ground.beats[beat]
        return Box(
            x: geometry.x(of: time.start),
            y: 0,
            width: time.length * geometry.row.scale,
            height: geometry.row.height
        )
    }

    func x(of position: Double) -> Double {
        geometry.x(of: position)
    }
}
