import SwiftUI

/// A line of the library: a picture, a title with a few words below it, and a length at the right.
struct LibraryRow<Picture: View>: View {
    /// The space beside the picture and the height of the line in points.
    private let spacing: CGFloat = 12
    private let height: CGFloat = 63

    /// The title of a song or a playlist.
    let title: String
    /// The words below the title, or nothing if there is nothing to say.
    let detail: String?
    /// Tells whether these words ask for something.
    let isDetailUrgent: Bool
    /// The length in seconds, or nothing if nobody needs it.
    let duration: Double?
    /// What stands at the left.
    @ViewBuilder let picture: Picture

    var body: some View {
        HStack(spacing: spacing) {
            picture
                .frame(width: Theme.coverSide, height: Theme.coverSide)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: Theme.TextSize.body, weight: .semibold))
                    .foregroundStyle(.ink)
                if let detail: String {
                    Text(detail)
                        .font(
                            .system(size: Theme.TextSize.detail, weight: isDetailUrgent ? .medium : .regular)
                        )
                        .foregroundStyle(isDetailUrgent ? .ink : .mutedInk)
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            if let duration: Double {
                Text(Duration.seconds(duration), format: .time(pattern: .minuteSecond))
                    .font(.system(size: Theme.TextSize.body))
                    .monospacedDigit()
                    .foregroundStyle(.mutedInk)
            }
        }
        .frame(minHeight: height)
        .contentShape(.rect)
    }
}
