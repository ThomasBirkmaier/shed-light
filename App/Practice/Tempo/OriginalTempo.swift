import SwiftUI

/// The original tempo: a button that leads back to it, or only the word once the song plays at that tempo.
struct OriginalTempo: View {
    /// The measures of the button in points.
    private enum Metrics {
        static let height: CGFloat = 30
        static let padding: CGFloat = 13
        /// The space beside the word without a button.
        static let wordPadding: CGFloat = 1
    }

    /// The words for what the screen shows.
    let wording: PracticeWording
    /// The size of the text in points.
    let size: CGFloat

    var body: some View {
        let isOriginal: Bool = wording.isOriginalTempo
        Text(wording.originalTempo)
            .font(.system(size: size, weight: isOriginal ? .regular : .medium))
            .monospacedDigit()
            .lineLimit(1)
            .foregroundStyle(isOriginal ? .mutedInk : .ink)
            .padding(.horizontal, isOriginal ? Metrics.wordPadding : Metrics.padding)
            .frame(height: Metrics.height)
            .overlay { Capsule().strokeBorder(isOriginal ? .clear : .rim) }
            .fixedSize()
    }
}
