import SwiftUI

/// Lists of the library with the songs below them, or beside them on an iPhone on its side.
struct LibraryColumns<Lists: View, Songs: View>: View {
    /// The space between the two columns in points.
    private let columnSpace: CGFloat = 40

    /// Tells whether the songs stand beside the lists.
    let isSplit: Bool
    /// The lists.
    @ViewBuilder let lists: Lists
    /// The songs.
    @ViewBuilder let songs: Songs

    var body: some View {
        if isSplit {
            HStack(alignment: .top, spacing: columnSpace) {
                VStack(alignment: .leading, spacing: 0) { lists }
                VStack(alignment: .leading, spacing: 0) { songs }
            }
        } else {
            VStack(alignment: .leading, spacing: 0) {
                lists
                songs
            }
        }
    }
}
