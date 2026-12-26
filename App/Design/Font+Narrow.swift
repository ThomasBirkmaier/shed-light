import SwiftUI

extension Font {
    /// The narrow font of the app, which leaves room for large letters.
    static func narrow(_ size: CGFloat, weight: Weight) -> Font {
        .system(size: size, weight: weight).width(.compressed)
    }
}
