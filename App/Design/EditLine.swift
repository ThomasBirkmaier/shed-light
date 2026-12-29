import SwiftUI

/// A line below a name that shows that a tap changes it.
struct EditLine: ViewModifier {
    /// The thickness of the line in points.
    private let thickness: CGFloat = 1

    /// Tells whether the drummer types.
    let isActive: Bool

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            Rectangle()
                .fill(isActive ? .ink : .hairline)
                .frame(height: thickness)
                .accessibilityHidden(true)
        }
    }
}
