import Notation

/// Where the times of the song are on the stage.
extension NotesCamera {
    /// The part of the song that the stage shows, without the space beside both ends of the song.
    var shownPart: Range<Double> { window.clamped(to: 0..<view.end) }

    /// The distance of the stick from the left edge of the stage while the notes flow below it, in points.
    var stickPlace: Double { view.margin + StageView.stickShare * view.room }

    /// Returns the distance of a time from the left edge of the stage in points.
    func x(of position: Double) -> Double {
        view.margin + (position - window.lowerBound) * scale
    }

    /// Returns the distances of both ends of a part of the song from the left edge of the stage in points.
    func x(of part: Range<Double>) -> Range<Double> {
        x(of: part.lowerBound)..<x(of: part.upperBound)
    }

    /// Returns the time at a distance from the left edge of the stage in points.
    func position(atX x: Double) -> Double {
        window.lowerBound + (x - view.margin) / scale
    }
}
