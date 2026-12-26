import SwiftUI

/// All gestures of the practice screen, below each other or in two columns.
struct GestureHints: View {
    /// The space between two columns in points.
    private static let columnSpace: CGFloat = 36
    /// The number of columns on an iPhone on its side.
    private static let wideCount: Int = 2

    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// The columns.
    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: Self.columnSpace, alignment: .top),
            count: verticalSizeClass == .compact ? Self.wideCount : 1
        )
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 0) {
            ForEach(GestureHint.all) { hint in
                GestureHintRow(hint: hint)
            }
        }
    }
}
