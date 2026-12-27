import SwiftUI

/// Shows the page with the notes where it stands on its way to the side and back.
struct SlidingNotes: ViewModifier {
    /// The width of the lines at the sides of the page in points.
    private static let lineWidth: CGFloat = 1

    /// The state of the app.
    let app: AppModel
    /// The width of the display.
    let width: CGFloat

    /// How far the page lies to the right of its place.
    private var way: CGFloat {
        guard app.isLibraryOpen else {
            return app.slide.distance
        }
        // The lines beside the page go out of view as well.
        let aside: CGFloat = width + Self.lineWidth
        return app.slide.isForward ? -aside : aside
    }

    /// The lines that set the page apart from the library; they lie outside of it.
    private var edges: some View {
        HStack(spacing: 0) {
            edge
            Spacer(minLength: 0)
            edge
        }
        .padding(.horizontal, -Self.lineWidth)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// A line from the top to the bottom.
    private var edge: some View {
        Rectangle()
            .fill(.hairline)
            .frame(width: Self.lineWidth)
    }

    func body(content: Content) -> some View {
        content
            .overlay { edges }
            // An offset of the page itself would also change where it takes the edges of the display to be.
            .visualEffect { [way] page, _ in page.offset(x: way) }
            .allowsHitTesting(!app.isLibraryOpen)
    }
}
