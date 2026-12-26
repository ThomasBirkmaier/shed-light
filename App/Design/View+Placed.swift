import SwiftUI

extension View {
    /// Puts the view at a place in a stack that starts in the upper left corner.
    func placed(in frame: CGRect) -> some View {
        self.frame(width: max(0, frame.width), height: max(0, frame.height))
            .offset(x: frame.minX, y: frame.minY)
    }
}
