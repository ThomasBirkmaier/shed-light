import SwiftUI

/// Lets the lower edge of a list fade out as long as more follows, so that nothing looks cut off.
struct ScrollFade: ViewModifier {
    /// The height of the fading edge in points.
    private static let height: CGFloat = 36

    /// Tells whether more follows below the edge.
    @State private var hasMore: Bool = true

    func body(content: Content) -> some View {
        content
            .scrollIndicatorsFlash(onAppear: true)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.visibleRect.maxY + 1 < geometry.contentSize.height
            } action: { _, hasMore in
                self.hasMore = hasMore
            }
            .mask {
                VStack(spacing: 0) {
                    Color.black
                    LinearGradient(
                        colors: [.black, hasMore ? .clear : .black],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: Self.height)
                }
            }
    }
}
