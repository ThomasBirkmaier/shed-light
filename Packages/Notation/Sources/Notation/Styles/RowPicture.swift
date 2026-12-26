/// A row drawn in one style, split by how often its parts change.
///
/// All marks count their points from the upper left corner of the row.
public protocol RowPicture: Sendable {
    /// The opacity of the hits that are already played.
    var playedOpacity: Double { get }

    /// The ground on which the hits stand: grid, numbers and names.
    ///
    /// - Parameter beat: The index of the beat that is played, or nothing if the row is not played.
    /// - Returns: The marks, which stay the same as long as the beat does.
    func ground(during beat: Int?) -> [Mark]

    /// The hits of the row.
    func hits() -> [Mark]

    /// The hits that sound at a time, drawn so that they stand out.
    ///
    /// - Parameter position: The time in sixteenth notes from the start of the song.
    /// - Returns: The marks to draw over the hits.
    func soundingHits(at position: Double) -> [Mark]

    /// The line that shows a time.
    ///
    /// - Parameter position: The time in sixteenth notes from the start of the song.
    /// - Returns: The marks to draw over everything else.
    func playhead(at position: Double) -> [Mark]

    /// The index of the beat that is played at a time, or nothing if the row does not show the time.
    ///
    /// - Parameter position: The time in sixteenth notes from the start of the song.
    /// - Returns: The index, counted from the first beat of the row.
    func beat(at position: Double) -> Int?

    /// The part of the ground that changes while a beat is played.
    ///
    /// - Parameter beat: The index of the beat, counted from the first beat of the row.
    /// - Returns: The part of the row, or nothing if the row has no such beat.
    func frame(ofBeat beat: Int) -> Box?

    /// The place of a time in the row.
    ///
    /// - Parameter position: The time in sixteenth notes from the start of the song.
    /// - Returns: The distance from the left edge of the row in points.
    func x(of position: Double) -> Double
}
