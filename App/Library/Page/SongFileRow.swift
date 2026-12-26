import SwiftUI

/// One line for a file of a song: what it is for, its name, and a way to choose another one.
struct SongFileRow: View {
    /// The space between the lines in points.
    private static let lineSpace: CGFloat = 2

    /// What the file is for, such as `Song without drums`.
    let title: String
    /// The name of the file, or nothing if the song does not have it.
    let name: String?
    /// The word for the choice, such as `Replace`.
    let action: String
    /// Lets the drummer choose a file.
    let choose: () -> Void

    var body: some View {
        Button(action: choose) {
            HStack(spacing: Theme.margin) {
                VStack(alignment: .leading, spacing: Self.lineSpace) {
                    Text(title)
                        .font(.system(size: Theme.TextSize.body))
                    Text(name ?? "No file")
                        .font(.system(size: Theme.TextSize.detail))
                        .foregroundStyle(.mutedInk)
                        // The end of a name often tells the exports of a song apart.
                        .truncationMode(.middle)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(action)
                    .font(.system(size: Theme.TextSize.detail, weight: .semibold))
            }
            .frame(minHeight: Theme.touchSize)
            .contentShape(.rect)
        }
        .foregroundStyle(.ink)
        .accessibilityLabel("\(title), \(name ?? "no file")")
        .accessibilityHint(action)
    }
}
