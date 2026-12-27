import SwiftUI

/// A sentence that tells what the app knows about the song, with at most one button.
struct OfferLine: View {
    /// The measures in points.
    private enum Metrics {
        static let spacing: CGFloat = 14
        static let below: CGFloat = 8
    }

    /// The state in one or two words, which stand out, or nothing if all is well.
    let warning: String?
    /// The sentence behind them.
    let text: String
    /// The words on the button, or nothing if there is nothing to do.
    let offer: String?
    /// Does what the button says.
    let accept: () -> Void

    /// The sentence, whose warning stands out.
    private var sentence: Text {
        let plain: Text = .init(text)
        return warning.map { warning in
            Text("\(Text(warning).fontWeight(.semibold).foregroundStyle(.ink)) \(plain)")
        } ?? plain
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.spacing) {
            sentence
                .font(.system(size: Theme.TextSize.detail))
                .monospacedDigit()
                .foregroundStyle(.mutedInk)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let offer: String {
                Button(offer, action: accept)
                    .buttonStyle(PillButtonStyle(isFilled: true))
            }
        }
        .frame(minHeight: Theme.touchSize)
        .padding(.bottom, Metrics.below)
    }
}
