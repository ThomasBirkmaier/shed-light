import SwiftUI

/// A large number that the drummer reads from an arm away.
struct ReadingNumber: View {
    /// The number.
    let number: String
    /// The measures.
    let style: ReadingStyle

    var body: some View {
        Text(number)
            .font(.system(size: style.size, weight: .medium))
            .tracking(style.tracking)
            .monospacedDigit()
            .fixedSize()
    }
}
