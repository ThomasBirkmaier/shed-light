import SwiftUI

/// The ground of the line of the song, a little different from that of the screen.
///
/// It has no edge, because a sharp one would cut the screen in two: it comes softly out of the ground above and below.
struct SongGround: View {
    /// How far the ground reaches above and below the line in points.
    static let reach: CGFloat = 14

    /// The lengths of the ways from the outside to the full color, above and below, in points.
    private static let upperWay: CGFloat = 33
    private static let lowerWay: CGFloat = 42
    /// The number of steps in which the color appears.
    private static let steps: Int = 8

    /// The height of the line in points.
    let height: CGFloat

    /// The height of the ground.
    private var fullHeight: CGFloat { height + Self.reach + Self.reach }

    /// How much of the color is there from the top to the bottom.
    private var stops: [Gradient.Stop] {
        let shares: [Double] = (0...Self.steps).map { step in Double(step) / Double(Self.steps) }
        let upper: [Gradient.Stop] = shares.map { share in
            stop(share, at: share * Self.upperWay / fullHeight)
        }
        let lower: [Gradient.Stop] = shares.reversed().map { share in
            stop(share, at: 1 - share * Self.lowerWay / fullHeight)
        }
        return upper + lower
    }

    var body: some View {
        Rectangle()
            .fill(.songGround)
            .mask { LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom) }
            .frame(height: fullHeight)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Returns how much of the color is there at a height.
    ///
    /// - Parameters:
    ///   - share: The part of the way from the outside to the full color.
    ///   - location: The height as a share of the ground.
    /// - Returns: The color, which starts and ends slowly, because an even way would show both ends.
    private func stop(_ share: Double, at location: CGFloat) -> Gradient.Stop {
        Gradient.Stop(color: .black.opacity((1 - cos(.pi * share)).half), location: location)
    }
}
