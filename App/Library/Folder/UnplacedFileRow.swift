import SwiftUI

/// A line for files without a song: a tap leads to the choice of a song, and "Yes" takes the suggested one.
struct UnplacedFileRow: View {
    /// The measures in points.
    private enum Metrics {
        static let height: CGFloat = 63
        static let answerHeight: CGFloat = 31
        static let answerPadding: CGFloat = 16
    }

    /// The names of the files.
    let title: String
    /// The question whether the files belong to a song, or what the drummer can do with them.
    let detail: String
    /// Leads to the choice of a song.
    let choose: () -> Void
    /// Takes the suggested song, or nothing if there is no suggestion.
    let accept: (() -> Void)?

    var body: some View {
        HStack(spacing: Theme.margin) {
            Button(action: choose) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .font(.system(size: Theme.TextSize.body, weight: .semibold))
                        .foregroundStyle(.ink)
                    Text(detail)
                        .font(.system(size: Theme.TextSize.detail))
                        .foregroundStyle(.mutedInk)
                }
                .multilineTextAlignment(.leading)
                .padding(.vertical, Theme.spacing)
                .frame(maxWidth: .infinity, minHeight: Metrics.height, alignment: .leading)
                .contentShape(.rect)
            }
            if let accept: () -> Void {
                Button(action: accept) { answer }
                    .accessibilityLabel("Yes, \(detail)")
                    .accessibilityInputLabels(["Yes"])
            }
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) { HairlineView() }
    }

    /// The word that takes the suggested song.
    private var answer: some View {
        Text("Yes")
            .font(.system(size: Theme.TextSize.body, weight: .semibold))
            .foregroundStyle(.ink)
            .padding(.horizontal, Metrics.answerPadding)
            .frame(height: Metrics.answerHeight)
            .background(.control, in: .capsule)
            .frame(minWidth: Theme.touchSize, minHeight: Theme.touchSize)
            .contentShape(.rect)
    }
}
