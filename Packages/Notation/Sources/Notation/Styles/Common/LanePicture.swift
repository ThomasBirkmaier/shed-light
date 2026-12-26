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
    /// An upright bar around a distance from the left edge.
    private static func bar(at center: Double, width: Double, top: Double, height: Double) -> Box {
        Box(x: center - width.half, y: top, width: width, height: height)
    }

    func ground(during beat: Int?) -> [Mark] {
        ground.marks(playedBeat: beat)
    }

    func hits() -> [Mark] {
        RowCaptions(geometry: geometry).marks + strokes
    }

    func playhead(at position: Double) -> [Mark] {
        let center = geometry.x(of: position)
        let top = RowGeometry.headHeight
        let height = geometry.row.height - top
        let gap = Self.bar(at: center, width: Playhead.gap, top: top, height: height)
        let line = Self.bar(at: center, width: Playhead.width, top: top, height: height)
        return [.fill(.box(gap), Palette.stage.tint), .fill(.box(line), Palette.now.tint)]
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
