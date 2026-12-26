import SwiftUI

/// A short text about what just changed.
struct NoticeView: View {
    /// How much the words shrink where they have little room.
    private static let smallestScale: CGFloat = 0.6

    /// The text.
    let notice: Notice

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.margin) {
            Text(notice.title)
                .font(.narrow(Theme.TextSize.notice, weight: .heavy))
            if let detail: String = notice.detail {
                Text(detail)
                    .font(.narrow(Theme.TextSize.button, weight: .semibold))
                    .foregroundStyle(.mutedInk)
            }
            Spacer(minLength: 0)
        }
        .lineLimit(1)
        .minimumScaleFactor(Self.smallestScale)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("notice")
    }
}
