import SwiftUI

/// The square cover of a song, an album or a playlist.
struct CoverView: View {
    /// The largest side in points of a cover that shows fewer rings.
    private static let smallSide: CGFloat = 90
    /// The width of the rim in points.
    private static let rimWidth: CGFloat = 1

    /// What the cover shows.
    let art: CoverArt
    /// The side of the cover in points.
    let side: CGFloat
    /// The rounding of the corners in points.
    let radius: CGFloat

    /// The disc in the detail that the size allows.
    private var cover: SongCover? { side > Self.smallSide ? art.cover : art.cover?.small }

    var body: some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(art.look.ground)
            .overlay {
                if let cover: SongCover {
                    CoverShape(cover: cover)
                        .fill(art.look.ink)
                        .transition(.opacity)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(.hairline, lineWidth: Self.rimWidth)
            }
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}
