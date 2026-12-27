import SwiftUI

/// The square cover of a song, an album or a playlist.
struct CoverView: View {
    /// The largest side in points of a cover that shows the small picture, or fewer rings.
    private static let smallSide: CGFloat = 90
    /// The width of the rim in points.
    private static let rimWidth: CGFloat = 1

    /// What the cover shows.
    let art: CoverArt
    /// The side of the cover in points.
    let side: CGFloat
    /// The rounding of the corners in points.
    let radius: CGFloat

    /// Tells whether the cover is too small for all details.
    private var isSmall: Bool { side <= Self.smallSide }

    var body: some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(art.look.ground)
            .overlay {
                if let picture: CoverPicture = art.picture {
                    Image(uiImage: isSmall ? picture.smallImage : picture.image)
                        .resizable()
                        .accessibilityHidden(true)
                        .transition(.opacity)
                } else if let cover: SongCover = isSmall ? art.cover?.small : art.cover {
                    CoverShape(cover: cover)
                        .fill(art.look.ink)
                        .transition(.opacity)
                }
            }
            .clipShape(.rect(cornerRadius: radius))
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(.hairline, lineWidth: Self.rimWidth)
            }
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}
