import SwiftUI

/// What the pages with songs have in common: their color, and free room for the player at the bottom.
struct LibraryPageLook: ViewModifier {
    /// The room at the bottom in points.
    private static let playerRoom: CGFloat = 84

    func body(content: Content) -> some View {
        content
            .contentMargins(.bottom, Self.playerRoom, for: .scrollContent)
            .scrollIndicators(.hidden)
            .background(.stage)
            .foregroundStyle(.ink)
            // Covers and rows have fixed sizes here, and the text fits them.
            .dynamicTypeSize(.large)
            .overlay(alignment: .top) {
                // The clock stays readable while songs move below it.
                Color.stage
                    .ignoresSafeArea(edges: .top)
                    .frame(height: 0)
            }
    }
}
