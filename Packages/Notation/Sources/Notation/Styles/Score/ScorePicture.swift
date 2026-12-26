/// A row in the style of a printed score, for drummers who read music.
///
/// A stem joins what is hit at one time, and a beam joins the hits of a beat. The drums keep the heights and the colors
/// that they have in the other styles.
struct ScorePicture: LanePicture {
    /// The measures of the ground and of what moves, in points.
    private enum Metrics {
        static let staffLineWidth: Double = 1
        static let growth: Double = 3
        /// The dark ring around a sounding head.
        static let ring: Double = 6
    }

    /// The width at the left of a row that holds the names of the drums and half of a head on the first beat.
    static let margin: Double = 70

    let playedOpacity: Double = 0.4
    let geometry: RowGeometry
    let ground: RowGround

    /// The heads of the hits.
    private let heads: ScoreHeads
    /// The stems and the beams between the hits.
    private let beams: ScoreBeams

    /// The thin lines that lead the eye along the snare and the hi-hat.
    private var staffLines: [Mark] {
        [Lane.snare, .hiHat].filter(geometry.lanes.contains).map { lane in
            let start = geometry.x(of: geometry.row.range.lowerBound)
            let line = Box(
                x: start,
                y: geometry.center(of: lane) - Metrics.staffLineWidth.half,
                width: geometry.x(of: geometry.row.range.upperBound) - start,
                height: Metrics.staffLineWidth
            )
            return .fill(.box(line), Palette.staffLine.tint)
        }
    }

    /// Prepares a row for drawing.
    init(row: Row) {
        geometry = RowGeometry(row: row, margin: Self.margin)
        ground = RowGround(geometry: geometry, beats: row.beats, division: .lines, nameTint: \.tint)
        heads = ScoreHeads(geometry: geometry)
        beams = ScoreBeams(geometry: geometry)
    }

    func ground(during beat: Int?) -> [Mark] {
        ground.marks(playedBeat: beat) + staffLines
    }

    func hits() -> [Mark] {
        beams.marks + geometry.row.ownNotes.flatMap(heads.marks)
    }

    func soundingHits(at position: Double) -> [Mark] {
        let sounding = geometry.row.ownNotes.filter { note in note.sounds(for: 1, at: position) }
        return sounding.flatMap { note in
            heads.marks(of: note, growth: Metrics.ring, tint: Palette.stage.tint)
                + heads.marks(of: note, growth: Metrics.growth, tint: Palette.now.tint)
        }
    }
}
