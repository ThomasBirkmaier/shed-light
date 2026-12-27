import SwiftUI

/// A page of plain rows: settings, and what a drummer can change about a song.
struct PlainPage<Content: View>: View {
    /// The largest width of the rows in points, so that a name and its control stay together.
    private let largestWidth: CGFloat = 520

    /// The name of the page.
    let title: String
    /// What the page is about if its name does not tell, or nothing.
    var subtitle: String = ""
    /// The rows.
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) { content }
                .frame(maxWidth: largestWidth)
                .padding(.horizontal, Theme.screenMargin)
                .padding(.bottom, Theme.margin)
                .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(.stage)
        .foregroundStyle(.ink)
        .limitedTextSize()
        .navigationTitle(title)
        .navigationSubtitle(subtitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}
