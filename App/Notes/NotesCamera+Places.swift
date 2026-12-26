import Notation

/// Where the times of the song are on the stage.
extension NotesCamera {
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
