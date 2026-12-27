import SwiftUI

/// A small sign beside the name of a setting that explains it on request.
struct InfoButton: View {
    /// The measures in points.
    private enum Metrics {
        /// How much of the space for the finger lies over the words before and after the sign.
        static let overlap: CGFloat = 10
        /// The width of the explanation, and the space around it.
        static let width: CGFloat = 250
        static let space: CGFloat = 16
    }

    /// The name of what the text explains.
    let name: String
    /// The explanation.
    let text: String

    /// Tells whether the explanation is open.
    @State private var isOpen: Bool = false

    var body: some View {
        Button("About “\(name)”", systemImage: "info.circle") { isOpen = true }
            .buttonStyle(IconButtonStyle(size: Theme.TextSize.choice, color: .mutedInk))
            .padding(.horizontal, -Metrics.overlap)
            .popover(isPresented: $isOpen) {
                Text(text)
                    .textSize(Theme.TextSize.detail)
                    .foregroundStyle(.ink)
                    // The line with the sign can have a limit, which must not hold for the explanation.
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: Metrics.width, alignment: .leading)
                    .padding(Metrics.space)
                    .accessibilityIdentifier("explanation")
                    .presentationCompactAdaptation(.popover)
            }
    }
}
