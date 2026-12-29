import SwiftUI

/// What a row shows that leads to another page: where to, and how things stand there.
struct WayRow: View {
    /// Where the row leads to.
    let title: String
    /// How things stand there, or nothing.
    let detail: String?

    var body: some View {
        HStack(spacing: Theme.spacing) {
            Text(title)
                .textSize(Theme.TextSize.body)
                .lineLimit(nil)
            Spacer(minLength: Theme.spacing)
            if let detail: String {
                Text(detail)
                    .textSize(Theme.TextSize.choice)
                    .monospacedDigit()
                    .foregroundStyle(.mutedInk)
            }
            WaySign()
        }
        .lineLimit(1)
        .frame(minHeight: Theme.touchSize)
        .contentShape(.rect)
    }
}
