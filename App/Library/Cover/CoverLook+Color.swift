import SwiftUI

/// The colors of the looks.
extension CoverLook {
    /// The color of the cover.
    var ground: Color {
        switch self {
        case .dark:
            .coverDark

        case .gray:
            .coverGray

        case .pale:
            .coverPale
        }
    }

    /// The color of the rings.
    var ink: Color {
        switch self {
        case .dark:
            .coverDarkInk

        case .gray:
            .coverGrayInk

        case .pale:
            .coverPaleInk
        }
    }
}
