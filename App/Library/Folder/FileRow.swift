import SwiftUI

/// The name of a file with a few words below it.
struct FileRow: View {
    /// The least height in points.
    private static let height: CGFloat = 52

    /// The name of the file.
    let name: String
    /// What the drummer should know about it.
    let detail: String
    /// Tells whether the row leads to another page.
    let leadsOn: Bool

    var body: some View {
        HStack(spacing: Theme.spacing) {
            VStack(alignment: .leading, spacing: 0) {
                Text(name)
                    .textSize(Theme.TextSize.body)
                    // The end of a name often tells the exports of a song apart.
                    .truncationMode(.middle)
                Text(detail)
                    .textSize(Theme.TextSize.choice)
                    .foregroundStyle(.mutedInk)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            if leadsOn {
                WaySign()
            }
        }
        .frame(minHeight: Self.height)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
