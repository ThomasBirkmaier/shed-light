import SwiftUI

extension View {
    /// Shows text in a size of the app that grows with the text size of the iPhone.
    ///
    /// - Parameters:
    ///   - size: The size in points if the drummer leaves the text size of the iPhone as it is.
    ///   - weight: The thickness of the letters.
    /// - Returns: The view with the size.
    func textSize(_ size: CGFloat, weight: Font.Weight) -> some View {
        modifier(TextSizing(size: size, weight: weight))
    }

    /// Shows text of the usual thickness in a size of the app that grows with the text size of the iPhone.
    func textSize(_ size: CGFloat) -> some View {
        textSize(size, weight: .regular)
    }

    /// Lets the text of a page grow only as far as a name and its control still have room beside each other.
    func limitedTextSize() -> some View {
        dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
