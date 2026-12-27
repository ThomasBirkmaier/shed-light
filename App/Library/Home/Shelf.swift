import SwiftUI

/// Tiles beside each other, which the drummer moves with a finger.
struct Shelf<Tiles: View>: View {
    /// The space in points between the content and the edge of the display, up to which the tiles run.
    let margin: CGFloat
    /// The space between the tiles in points.
    let spacing: CGFloat
    /// The tiles.
    @ViewBuilder let tiles: Tiles

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: spacing) { tiles }
                .scrollTargetLayout()
        }
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .padding(.horizontal, -margin)
        .fixedSize(horizontal: false, vertical: true)
    }
}
