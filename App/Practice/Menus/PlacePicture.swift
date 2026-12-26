import Notation
import SwiftUI

/// The hits of a place as a small picture, by which a drummer knows a fill at a glance.
struct PlacePicture: View {
    /// The size of the picture in points; a place of one bar fills it too, so that all names stand in one line.
    private static let width: CGFloat = 89
    private static let height: CGFloat = 34
    /// The space between two bars.
    private static let spacing: CGFloat = 1
    /// The rounding of a bar.
    private static let radius: CGFloat = 4
    /// The largest number of bars that have room in a row of the list.
    private static let largestCount: Int = 2

    /// The song.
    let picture: SongPicture
    /// The indices of the bars that the place touches.
    let bars: ClosedRange<Int>

    /// The number of pixels in a point.
    @Environment(\.displayScale)
    private var scale: CGFloat

    /// The hits of the bars.
    private var thumbnails: [BarThumbnail] {
        BarThumbnail.all(
            of: Array(picture.measures[bars].prefix(Self.largestCount)),
            score: picture.score,
            fills: picture.fills
        )
    }

    /// The width of one bar.
    private var barWidth: CGFloat {
        let count: CGFloat = .init(min(bars.count, Self.largestCount))
        return (Self.width - Self.spacing * (count - 1)) / count
    }

    var body: some View {
        HStack(spacing: Self.spacing) {
            ForEach(Array(thumbnails.enumerated()), id: \.offset) { index, thumbnail in
                bar(thumbnail, number: index + 1)
            }
        }
        .accessibilityHidden(true)
    }

    /// The picture of a bar.
    @ViewBuilder
    private func bar(_ thumbnail: BarThumbnail, number: Int) -> some View {
        let marks: [Mark] = thumbnail.marks(
            width: barWidth,
            height: Self.height,
            number: number
        )
        if let image: CGImage = MarkPainter.image(
            of: marks,
            in: CGRect(x: 0, y: 0, width: barWidth, height: Self.height),
            scale: scale
        ) {
            Image(decorative: image, scale: scale)
                .background(.white.opacity(Theme.controlOpacity))
                .clipShape(.rect(cornerRadius: Self.radius))
        }
    }
}
