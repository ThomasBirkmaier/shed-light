import SwiftUI

extension Brightness {
    /// The look of the app, or nothing if the iPhone decides.
    var colorScheme: ColorScheme? {
        switch self {
        case .automatic:
            nil

        case .dark:
            .dark

        case .light:
            .light
        }
    }
}
