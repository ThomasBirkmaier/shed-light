import SwiftUI

/// Keeps the content away from the edges of a display whose corners and cameras leave no room there already.
struct LeastMargins: ViewModifier {
    /// The least distance from the left and the right edge in points.
    let sides: CGFloat
    /// The least distance from the lower edge in points.
    let bottom: CGFloat

    /// The room that the system leaves at the edges.
    @State private var room: EdgeInsets = .init()

    func body(content: Content) -> some View {
        content
            .padding(.leading, max(0, sides - room.leading))
            .padding(.trailing, max(0, sides - room.trailing))
            .padding(.bottom, max(0, bottom - room.bottom))
            .onGeometryChange(for: EdgeInsets.self) { view in
                view.safeAreaInsets
            } action: { insets in
                room = insets
            }
    }
}
