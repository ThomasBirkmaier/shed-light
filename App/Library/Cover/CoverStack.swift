import SwiftUI

/// The covers of the songs of a playlist in one square, so that a playlist does not look like a song.
struct CoverStack: View {
    /// The covers as `CoverRack` chooses them: one for the square, or one for each quarter.
    let arts: [CoverArt]
    /// The side of the square in points.
    let side: CGFloat
    /// The rounding of the corners in points.
    let radius: CGFloat

    var body: some View {
        let columns: Range<Int> = 0..<(arts.count > 1 ? CoverRack.columnCount : 1)
        VStack(spacing: 0) {
            ForEach(columns, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(columns, id: \.self) { column in
                        CoverView(
                            art: art(at: row * columns.count + column),
                            side: side / CGFloat(columns.count),
                            radius: 0
                        )
                    }
                }
            }
        }
        .clipShape(.rect(cornerRadius: radius))
    }

    /// The cover for a place in the square; it is empty for a playlist without a song.
    private func art(at place: Int) -> CoverArt {
        arts.isEmpty ? CoverArt(picture: nil, cover: nil, look: .pale) : arts[place]
    }
}
