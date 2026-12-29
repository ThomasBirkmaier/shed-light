import SwiftUI

/// Shows text in a size of the app that grows with the text size that the drummer chose for the iPhone.
struct TextSizing: ViewModifier {
    /// The size in points.
    @ScaledMetric private var size: CGFloat
    /// The thickness of the letters.
    private let weight: Font.Weight

    /// Prepares a text size.
    ///
    /// - Parameters:
    ///   - size: The size in points if the drummer leaves the text size of the iPhone as it is.
    ///   - weight: The thickness of the letters.
    init(size: CGFloat, weight: Font.Weight) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
        self.weight = weight
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight))
    }
}
