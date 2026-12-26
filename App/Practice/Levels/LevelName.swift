import SwiftUI

/// The name of a part of the sound, which is red and pale as long as the part is silent.
struct LevelName: View {
    /// How much of the red a silent part keeps.
    private static let mutedOpacity: Double = 0.6

    /// The name.
    let name: String
    /// Tells whether the part is silent.
    let isMuted: Bool
    /// The size of the text in points.
    let size: CGFloat

    var body: some View {
        Text(name)
            .font(.system(size: size, weight: isMuted ? .regular : .semibold))
            .lineLimit(1)
            .foregroundStyle(isMuted ? .mutedRed : .ink)
            .opacity(isMuted ? Self.mutedOpacity : 1)
    }
}
