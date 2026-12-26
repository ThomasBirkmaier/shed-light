import SwiftUI

/// The black shape that grows out of the camera island.
nonisolated struct IslandShape: Shape {
    /// The place of the shape.
    let frame: CGRect
    /// The radius of its corners in points.
    let radius: CGFloat

    func path(in _: CGRect) -> Path {
        Path(roundedRect: frame, cornerRadius: radius)
    }
}
