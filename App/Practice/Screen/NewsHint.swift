import SwiftUI

/// A few words about new files of the song, which go away when the song plays.
struct NewsHint: View {
    /// What the drummer practices.
    let model: PracticeModel

    var body: some View {
        if let news: String = model.news {
            Text(news)
                .font(.system(size: Theme.TextSize.detail))
                .foregroundStyle(.mutedInk)
                .lineLimit(1)
                // On an iPhone on its side, the words lie above the notes, which are the button.
                .allowsHitTesting(false)
        }
    }
}
