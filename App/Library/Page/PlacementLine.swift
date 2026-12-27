import SwiftUI

/// The sentence that tells how sure the place of the notes is, with at most one button.
struct PlacementLine: View {
    /// The measures in points.
    private enum Metrics {
        static let spacing: CGFloat = 14
        static let below: CGFloat = 8
    }

    /// The words.
    let words: PlacementWords
    /// Does what the button says.
    let accept: (PlacementWords.Offer) -> Void

    /// The sentence, whose warning stands out.
    private var sentence: Text {
        let text: Text = .init(words.text)
        return words.warning.map { warning in
            Text("\(Text(warning).fontWeight(.semibold).foregroundStyle(.ink)) \(text)")
        } ?? text
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.spacing) {
            sentence
                .font(.system(size: Theme.TextSize.detail))
                .monospacedDigit()
                .foregroundStyle(.mutedInk)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let offer: PlacementWords.Offer = words.offer {
                Button(offer == .confirm ? "Looks right" : "Undo") { accept(offer) }
                    .buttonStyle(PillButtonStyle(isFilled: true))
            }
        }
        .frame(minHeight: Theme.touchSize)
        .padding(.bottom, Metrics.below)
    }
}
