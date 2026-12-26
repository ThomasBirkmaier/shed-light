import SwiftUI

/// The covers of the first songs of a playlist in one square, so that a playlist does not look like a song.
struct CoverStack: View {
    /// The number of covers beside each other.
    private static let columnCount: Int = 2

    /// The covers of the songs; they start again if there are too few of them.
    let arts: [CoverArt]
    /// The side of the square in points.
    let side: CGFloat
    /// The rounding of the corners in points.
    let radius: CGFloat

    var body: some View {
        let columns: Range<Int> = 0..<Self.columnCount
        VStack(spacing: 0) {
            ForEach(columns, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(columns, id: \.self) { column in
                        CoverView(
                            art: art(at: row * Self.columnCount + column),
                            side: side / CGFloat(Self.columnCount),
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
        arts.isEmpty ? CoverArt(cover: nil, look: .pale) : arts[place % arts.count]
    }
}
