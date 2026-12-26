import SwiftUI

/// The number for the tempo in the size that it has in the open shape.
struct IslandNumber: View {
    /// The size of the digits in points, and how much closer than usual they stand.
    private static let size: CGFloat = 50
    private static let tracking: CGFloat = -2.3

    /// The tempo in beats per minute.
    let tempo: Int

    var body: some View {
        Text(tempo, format: .number)
            .font(.system(size: Self.size, weight: .medium))
            .tracking(Self.tracking)
            .monospacedDigit()
            .fixedSize()
    }
}
